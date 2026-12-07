"""Unit tests for Track A local LLM + MCP voice agent (reconstruction/agent)."""
import asyncio
from contextlib import asynccontextmanager
import importlib
import json
import os
import queue
import struct
import sys
import tempfile
import threading
import types
import unittest
import urllib.request

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
AGENT_DIR = os.path.join(ROOT, "reconstruction", "agent")
if AGENT_DIR not in sys.path:
    sys.path.insert(0, AGENT_DIR)


def _install_stub_modules():
    """Install lightweight stubs for optional heavy runtime dependencies."""
    if "ollama" not in sys.modules:
        ollama_mod = types.ModuleType("ollama")

        class AsyncClient:
            def __init__(self, host=None):
                self.host = host

            async def chat(self, **kwargs):
                raise NotImplementedError

        ollama_mod.AsyncClient = AsyncClient
        sys.modules["ollama"] = ollama_mod

    if "pychromecast" not in sys.modules:
        pc_mod = types.ModuleType("pychromecast")
        pc_mod.Chromecast = object
        pc_mod.get_chromecasts = lambda timeout=10: ([], None)
        disc_mod = types.ModuleType("pychromecast.discovery")
        disc_mod.stop_discovery = lambda browser: None
        pc_mod.discovery = disc_mod
        sys.modules["pychromecast"] = pc_mod
        sys.modules["pychromecast.discovery"] = disc_mod

    if "numpy" not in sys.modules:
        np_mod = types.ModuleType("numpy")
        np_mod.int16 = "int16"
        np_mod.float32 = "float32"

        class _FakeArray(list):
            def astype(self, _dtype):
                return self

            def __truediv__(self, val):
                return _FakeArray([x / val for x in self])

            def __pow__(self, p):
                return _FakeArray([x ** p for x in self])

        np_mod.frombuffer = lambda buf, dtype=None: _FakeArray(
            struct.unpack(f"<{len(buf) // 2}h", buf)
        )
        np_mod.mean = lambda arr: sum(arr) / max(len(arr), 1)
        np_mod.sqrt = lambda val: val ** 0.5
        sys.modules["numpy"] = np_mod

    if "sounddevice" not in sys.modules:
        sd_mod = types.ModuleType("sounddevice")

        class RawInputStream:
            def __init__(self, **kwargs):
                self.kwargs = kwargs

            def __enter__(self):
                return self

            def __exit__(self, *args):
                return False

        sd_mod.RawInputStream = RawInputStream
        sys.modules["sounddevice"] = sd_mod


_install_stub_modules()

mcp_pool_mod = importlib.import_module("mcp_pool")
llm_mod = importlib.import_module("llm")
tts_mod = importlib.import_module("tts")
voice_loop_mod = importlib.import_module("voice_loop")


class FakeTool:
    def __init__(self, name, description, schema):
        self.name = name
        self.description = description
        self.inputSchema = schema


class FakeTextContent:
    def __init__(self, text):
        self.text = text


class FakeToolResult:
    def __init__(self, texts):
        self.content = [FakeTextContent(t) for t in texts]


class FakeListToolsResult:
    def __init__(self, tools):
        self.tools = tools


class FakeClientSession:
    def __init__(self, read, write):
        self.read = read
        self.write = write
        self.initialized = False
        self.closed = False
        self.calls = []

    async def __aenter__(self):
        return self

    async def __aexit__(self, exc_type, exc, tb):
        self.closed = True

    async def initialize(self):
        self.initialized = True

    async def list_tools(self):
        return FakeListToolsResult([
            FakeTool("get_time", "Get current time", {"type": "object", "properties": {}}),
        ])

    async def call_tool(self, name, arguments):
        self.calls.append((name, arguments))
        return FakeToolResult([f"called:{name}:{arguments.get('tz', 'utc')}"])


class TestMCPPool(unittest.TestCase):
    def test_start_call_and_close_with_stdio_context(self):
        created_sessions = []
        stdio_closed = []

        @asynccontextmanager
        async def fake_stdio_client(params):
            try:
                yield ("read-stream", "write-stream")
            finally:
                stdio_closed.append(params.command)

        class FakeParams:
            def __init__(self, command, args, env):
                self.command = command
                self.args = args
                self.env = env

        def session_factory(r, w):
            s = FakeClientSession(r, w)
            created_sessions.append(s)
            return s

        orig = (
            mcp_pool_mod.HAS_MCP,
            getattr(mcp_pool_mod, "stdio_client", None),
            getattr(mcp_pool_mod, "ClientSession", None),
            getattr(mcp_pool_mod, "StdioServerParameters", None),
        )
        mcp_pool_mod.HAS_MCP = True
        mcp_pool_mod.stdio_client = fake_stdio_client
        mcp_pool_mod.ClientSession = session_factory
        mcp_pool_mod.StdioServerParameters = FakeParams
        try:
            async def run():
                pool = mcp_pool_mod.MCPPool(servers=[
                    {"name": "clock", "command": "clock-mcp", "args": []}
                ])
                await pool.start()
                schemas = pool.tool_schemas()
                self.assertEqual(len(schemas), 1)
                self.assertEqual(schemas[0]["function"]["name"], "get_time")
                out = await pool.call("get_time", {"tz": "Europe/Paris"})
                self.assertEqual(out, "called:get_time:Europe/Paris")
                self.assertEqual(await pool.call("missing", {}), "[unknown tool: missing]")
                await pool.close()

            asyncio.run(run())
            self.assertEqual(len(created_sessions), 1)
            self.assertTrue(created_sessions[0].initialized)
            self.assertTrue(created_sessions[0].closed)
            self.assertEqual(stdio_closed, ["clock-mcp"])
        finally:
            (
                mcp_pool_mod.HAS_MCP,
                mcp_pool_mod.stdio_client,
                mcp_pool_mod.ClientSession,
                mcp_pool_mod.StdioServerParameters,
            ) = orig


class TestLLMRespond(unittest.TestCase):
    def test_tool_round_and_think_stripping(self):
        class FakeFn:
            def __init__(self, name, arguments):
                self.name = name
                self.arguments = arguments

        class FakeTC:
            def __init__(self, name, arguments):
                self.function = FakeFn(name, arguments)

        class FakeMsg:
            def __init__(self, content, tool_calls=None):
                self.content = content
                self.tool_calls = tool_calls

        class FakeResp:
            def __init__(self, msg):
                self.message = msg

        class FakeClient:
            def __init__(self):
                self.seen_messages = []

            async def chat(self, **kwargs):
                self.seen_messages.append(list(kwargs["messages"]))
                if len(self.seen_messages) == 1:
                    return FakeResp(FakeMsg("", [FakeTC("echo", '{"msg":"hi"}')]))
                return FakeResp(FakeMsg("<think>internal reasoning</think>\nBonjour!"))

        class FakePool:
            def tool_schemas(self):
                return [{"type": "function", "function": {"name": "echo"}}]

            async def call(self, name, args):
                return f"{name}:{args['msg']}"

        fake_client = FakeClient()
        orig_client = llm_mod._client
        llm_mod._client = fake_client
        try:
            reply = asyncio.run(llm_mod.respond("Dis bonjour", FakePool()))
            self.assertEqual(reply, "Bonjour!")
            self.assertEqual(len(fake_client.seen_messages), 2)
            # Second call includes serialized dict tool_calls + tool response
            second = fake_client.seen_messages[1]
            self.assertEqual(second[2]["role"], "assistant")
            self.assertEqual(second[2]["tool_calls"][0]["function"]["arguments"], {"msg": "hi"})
            self.assertEqual(second[3], {"role": "tool", "content": "echo:hi"})
        finally:
            llm_mod._client = orig_client


class TestTTS(unittest.TestCase):
    def test_raw_to_wav_and_model_sample_rate(self):
        raw = b"\x01\x00\x02\x00" * 10
        wav = tts_mod._raw_to_wav(raw, sample_rate=16000, channels=1, sampwidth=2)
        self.assertEqual(wav[:4], b"RIFF")
        self.assertEqual(wav[8:12], b"WAVE")
        sr = struct.unpack("<I", wav[24:28])[0]
        self.assertEqual(sr, 16000)
        self.assertEqual(wav[44:], raw)

        with tempfile.TemporaryDirectory() as td:
            model = os.path.join(td, "voice.onnx")
            with open(model + ".json", "w") as f:
                json.dump({"audio": {"sample_rate": 16000}}, f)
            self.assertEqual(tts_mod._model_sample_rate(model), 16000)
            self.assertEqual(tts_mod._model_sample_rate(os.path.join(td, "missing.onnx")), 22050)

    def test_synthesise_serves_wav_over_http(self):
        with tempfile.TemporaryDirectory() as td:
            fake_piper = os.path.join(td, "fake_piper.py")
            with open(fake_piper, "w") as f:
                f.write("#!/usr/bin/env python3\nimport sys; sys.stdout.buffer.write(b'\\x00\\x01' * 100)\n")
            os.chmod(fake_piper, 0o755)

            orig_bin = tts_mod.PIPER_BINARY
            orig_port = tts_mod.TTS_SERVE_PORT
            orig_base = tts_mod.TTS_CAST_URL_BASE
            orig_started = tts_mod._server_started
            tts_mod.PIPER_BINARY = fake_piper
            tts_mod.TTS_SERVE_HOST = "127.0.0.1"
            tts_mod.TTS_SERVE_PORT = 18765
            tts_mod.TTS_CAST_URL_BASE = "http://127.0.0.1:18765"
            tts_mod._server_started = False
            try:
                url = tts_mod.synthesise("hello")
                with urllib.request.urlopen(url, timeout=3) as r:
                    data = r.read()
                self.assertEqual(r.status, 200)
                self.assertEqual(data[:4], b"RIFF")
                self.assertEqual(len(data), 44 + 200)
            finally:
                tts_mod.PIPER_BINARY = orig_bin
                tts_mod.TTS_SERVE_PORT = orig_port
                tts_mod.TTS_CAST_URL_BASE = orig_base
                tts_mod._server_started = orig_started


class TestVoiceLoop(unittest.TestCase):
    def test_record_until_silence_and_short_utterance_threshold(self):
        q = queue.Queue()
        stop = threading.Event()
        loud = struct.pack("<1280h", *([5000] * 1280))
        quiet = b"\x00\x00" * 1280
        q.put(loud)
        # VAD_SILENCE_SEC = 1.2s => 19200 samples => 15 quiet chunks of 1280 samples
        for _ in range(16):
            q.put(quiet)
        pcm = voice_loop_mod._record_until_silence(q, stop)
        self.assertGreater(len(pcm), (voice_loop_mod.MIC_SAMPLE_RATE * 2) // 4)

    def test_callback_nonblocking_when_queue_full(self):
        captured_kw = {}

        class FakeStream:
            def __init__(self, **kw):
                captured_kw.update(kw)

            def __enter__(self):
                cb = captured_kw["callback"]
                # Overflow maxsize=200 without blocking
                for i in range(250):
                    cb(bytes([i % 256]) * 16, 8, None, None)
                return self

            def __exit__(self, *args):
                return False

        orig_stream = voice_loop_mod.sd.RawInputStream
        orig_wake = voice_loop_mod.wake_mod.listen_for_wake
        voice_loop_mod.sd.RawInputStream = FakeStream
        voice_loop_mod.wake_mod.listen_for_wake = lambda q, ev: False
        try:
            asyncio.run(voice_loop_mod.run(None))
            self.assertIn("callback", captured_kw)
        finally:
            voice_loop_mod.sd.RawInputStream = orig_stream
            voice_loop_mod.wake_mod.listen_for_wake = orig_wake


if __name__ == "__main__":
    unittest.main()
