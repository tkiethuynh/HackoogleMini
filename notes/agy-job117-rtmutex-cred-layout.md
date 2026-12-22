# Linux 3.8 Real-Time Mutex & Credential Layout Reference (32-bit ARM)

Reference note for Linux 3.8.x on 32-bit ARM (EABI; 4-byte pointers/`int`/`long`). Figures depending on `.config` options are marked **(estimate)**.

## 1. `struct rt_mutex_waiter` Layout (32-bit ARM, Linux 3.8)

In `kernel/rtmutex_common.h` (Linux 3.8), `struct rt_mutex_waiter` uses two `struct plist_node` fields (`list_entry`—corresponding to `tree_entry` in 5.x rb-tree code—and `pi_list_entry`). With `CONFIG_DEBUG_PI_LIST=n` and `CONFIG_DEBUG_RT_MUTEXES=n`, each `plist_node` is 20 bytes (`int prio` [4B], `struct list_head prio_list` [8B], `struct list_head node_list` [8B]):

- `+0x00` (0), 20 B: `struct plist_node list_entry` (`prio` +0, `prio_list` +4, `node_list` +12) — *confident (non-debug)*
- `+0x14` (20), 20 B: `struct plist_node pi_list_entry` (`prio` +20, `prio_list` +24, `node_list` +32) — *confident (non-debug)*
- `+0x28` (40), 4 B: `struct task_struct *task` — *confident (non-debug)*
- `+0x2c` (44), 4 B: `struct rt_mutex *lock` — *confident (non-debug)*

**Total size:** **48 bytes (`0x30`)** (confident, non-debug). With `CONFIG_DEBUG_RT_MUTEXES=y`, three trailing fields (`ip`, `deadlock_task_pid`, `deadlock_lock`) add 12 bytes to **60 bytes (`0x3c`) (estimate)**. With `CONFIG_DEBUG_PI_LIST=y`, each `plist_node` gains a `spinlock_t *` (+8 B total, **estimate**).

## 2. `struct task_struct` Priority & PI Bookkeeping Fields

`struct task_struct` offsets vary substantially by `.config` (`CONFIG_SMP`, `CONFIG_CGROUPS`, `CONFIG_LOCKDEP`, `CONFIG_SCHEDSTATS`, etc.); all offsets below are **estimates**:

- **Priority fields (4-byte `int` each, contiguous):**
  - `prio`: `~+0x28` to `+0x34` **(estimate)**
  - `static_prio`: `prio` + 4 B (`~+0x2c` to `+0x38`) **(estimate)**
  - `normal_prio`: `static_prio` + 4 B (`~+0x30` to `+0x3c`) **(estimate)**
- **PI bookkeeping (`#ifdef CONFIG_RT_MUTEXES`):**
  - `struct plist_head pi_waiters` (8 B, single `list_head` when `CONFIG_DEBUG_PI_LIST=n`): immediately follows `raw_spinlock_t pi_lock`, around `~+0x280` to `+0x450` **(estimate)**.
  - `struct rt_mutex_waiter *pi_blocked_on` (4 B): `pi_waiters` + 8 B **(estimate)**.
  - `pi_top_task`: **absent** in mainline 3.8 (introduced in 4.x); 3.8 reads the top PI waiter via `plist_first_entry` on `pi_waiters`.

## 3. RT-Mutex Waiter Lifecycle & Invariants

`rt_mutex_waiter` is normally stack-allocated in the blocking path (`rt_mutex_slowlock`, `futex_lock_pi`, etc.) with `waiter->task = task` and `waiter->lock = lock`.

1. **Enqueue (`task_blocks_on_rt_mutex`):** Under `lock->wait_lock` and `task->pi_lock`, `waiter` is added to `lock->wait_list` (`rt_mutex_enqueue`), and **`task->pi_blocked_on` is set to `waiter`**. If `lock` is owned and `waiter` is the new top waiter on `lock`, `waiter` is added to `owner->pi_waiters` (`rt_mutex_enqueue_pi`), and `rt_mutex_adjust_prio_chain` propagates PI.
2. **Blocked state:** While queued on `lock->wait_list`, `task->pi_blocked_on == waiter` must hold, and `waiter`'s backing stack frame must remain live.
3. **Removal (`remove_waiter` / `wakeup_next_waiter`):** Under `lock->wait_lock` and `task->pi_lock`, **`task->pi_blocked_on` is cleared to `NULL`**, `waiter` is dequeued from `lock->wait_list` and (if top waiter) from `owner->pi_waiters`, and any new top waiter is promoted to `owner->pi_waiters` before recalculating priority.
4. **Rollback on failed enqueue:** If enqueueing or PI propagation fails (`-EDEADLK`, signal, timeout, or requeue-PI error), `remove_waiter` (or equivalent rollback) must dequeue `waiter` from `lock->wait_list` and `owner->pi_waiters` and **reset `task->pi_blocked_on = NULL`** before the stack frame exits, preventing dangling stack pointers.

## 4. `struct cred` Layout (32-bit ARM, Linux 3.8)

With `CONFIG_DEBUG_CREDENTIALS=n` (`include/linux/cred.h`), the leading fields have fixed 32-bit ARM offsets (`kuid_t`/`kgid_t` = 4 B; `kernel_cap_t` = `__u32 cap[2]` = 8 B):

- `+0x00` (0), 4 B: `atomic_t usage` — *confident (non-debug)*
- `+0x04`–`+0x20`, 32 B: `uid`, `gid`, `suid`, `sgid`, `euid`, `egid`, `fsuid`, `fsgid` (4 B each, in order) — *confident (non-debug)*
- `+0x24` (36), 4 B: `unsigned securebits` — *confident (non-debug)*
- `+0x28` (40), 8 B: `kernel_cap_t cap_inheritable` — *confident (non-debug)*
- `+0x30` (48), 8 B: `kernel_cap_t cap_permitted` — *confident (non-debug)*
- `+0x38` (56), 8 B: `kernel_cap_t cap_effective` — *confident (non-debug)*
- `+0x40` (64), 8 B: `kernel_cap_t cap_bset` — *confident (non-debug)*

Config-dependent fields follow `+0x48`:
- `CONFIG_KEYS`: `jit_keyring` (1 B + 3 B pad) + keyring pointers (`session_keyring`, `process_keyring`, `thread_keyring`, `request_key_auth`; ~20 B total) **(estimate)**.
- `CONFIG_SECURITY`: `void *security` (4 B) **(estimate)**.
- `struct user_struct *user` (4 B): `+0x48` (without `KEYS`/`SECURITY`) to `~+0x60` (with both) **(estimate)**.
- `struct user_namespace *user_ns` (4 B): `user` + 4 B (`+0x4c` to `~+0x64`) **(estimate)**, followed by `group_info` (4 B) and `rcu` (8 B).

## 5. `struct cred` Size & Slab Cache (32-bit ARM, Linux 3.8)

- **Size:** **92 bytes (`0x5c`)** without `CONFIG_KEYS`/`CONFIG_SECURITY`/`CONFIG_DEBUG_CREDENTIALS` (confident for that config); **~116 bytes (`0x74`) (estimate)** with `CONFIG_KEYS` and `CONFIG_SECURITY` enabled, rounded by slab/cacheline alignment typically to **96 or 128 bytes (estimate)**.
- **Slab cache:** **Yes**—allocated from the dedicated `kmem_cache` **`cred_jar`**, initialized in `cred_init()` (`kernel/cred.c`) with `SLAB_HWCACHE_ALIGN | SLAB_PANIC` (under SLUB, it may merge with matching-size caches unless merging is disabled).
