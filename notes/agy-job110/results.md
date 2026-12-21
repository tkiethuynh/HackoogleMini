# Linux Numeric Task Identifier Allocation (3.8 Era and Later)

## 1. `alloc_pid()` and `alloc_pidmap()` in `kernel/pid.c`

In Linux 3.8, each `struct pid_namespace` (`include/linux/pid_namespace.h`) maintains `last_pid` and a `pidmap` array of `struct pidmap` pages (`page` bitmap and `atomic_t nr_free`). During task creation (`copy_process()` in `kernel/fork.c`), `alloc_pid()` in `kernel/pid.c` allocates a `struct pid` and calls `alloc_pidmap(tmp)` per namespace level.

`alloc_pidmap()` reads `last = pid_ns->last_pid` and sets `pid = last + 1`. If `pid >= pid_max`, it wraps to `RESERVED_PIDS` (`300`). It computes `offset = pid & BITS_PER_PAGE_MASK`, `map = &pid_ns->pidmap[pid / BITS_PER_PAGE]`, and `max_scan = DIV_ROUND_UP(pid_max, BITS_PER_PAGE) - !offset`.

The outer loop runs `for (i = 0; i <= max_scan; ++i)`:
1. If `!map->page`, it allocates a zeroed page lazily.
2. If `atomic_read(&map->nr_free)` is non-zero, an inner `do { ... } while (offset < BITS_PER_PAGE && pid < pid_max)` loop calls `test_and_set_bit(offset, map->page)`. Claiming a zero bit decrements `map->nr_free`, updates `pid_ns->last_pid` via `set_last_pid(pid_ns, last, pid)` (`cmpxchg`), and returns `pid`. Otherwise, `offset = find_next_offset(map, offset)` (`find_next_zero_bit`) finds the next free bit and `mk_pid(pid_ns, map, offset)` recomputes `pid`.
3. When the page ends or `pid >= pid_max`, if `map < &pid_ns->pidmap[(pid_max - 1) / BITS_PER_PAGE]`, it advances `++map` with `offset = 0`; else it wraps to `map = &pid_ns->pidmap[0]`, `offset = RESERVED_PIDS` (breaking if `last == offset`), updating `pid = mk_pid(pid_ns, map, offset)`. Exhausting `max_scan` returns `-1`, and `alloc_pid()` returns `-EAGAIN`.

**Reserved low identifiers:** `RESERVED_PIDS` (`300`) protects `[1, 299]` after wrap-around (`pid_max_min` is `RESERVED_PIDS + 1`). When `create_pid_namespace()` (`kernel/pid_namespace.c`) creates a namespace, `last_pid` starts at `0` with bit `0` set, so initial allocations hand out `1..299` on the first pass; only once `pid >= pid_max` does `alloc_pidmap()` wrap to `RESERVED_PIDS`.

**Later changes:** In Linux 4.15, `kernel/pid.c` replaced `pidmap` and `alloc_pidmap()` with `idr_alloc_cyclic(&tmp->idr, NULL, pid_min, pid_max, GFP_ATOMIC)` under `pidmap_lock`, setting `pid_min = RESERVED_PIDS` once `idr_get_cursor(&tmp->idr) > RESERVED_PIDS`.

## 2. Nested Process Namespaces

Each `struct pid_namespace` has its own `pidmap` (or `idr`), `last_pid` (or IDR cursor), `level`, and `parent`. In `alloc_pid(ns)`, `pid->level = ns->level`, and a loop walks `for (i = ns->level; i >= 0; i--)` via `tmp = tmp->parent`, allocating one identifier per level and storing `(nr, tmp)` in `pid->numbers[i]` (`struct upid`). One task creation thus consumes one identifier in every namespace up to `init_pid_ns` (level `0`).

## 3. Counter Relationship Between Parent and Child

If `B` has `parent = A`, creating two tasks consecutively in `B` invokes `alloc_pidmap()` on both `B` and `A` twice, advancing `B->last_pid` and `A->last_pid` by 2 each (absent collisions). However, the numeric offset `(id_in_A - id_in_B)` can change over time whenever:
- Tasks are spawned in `A` or a sibling child namespace of `A` (advancing `A->last_pid` alone).
- `A` or `B` wraps from `pid_max` to `RESERVED_PIDS` independently.
- Either namespace skips occupied slots or updates its counter via `/proc/sys/kernel/ns_last_pid`.

## 4. Translation: `pid_nr_ns()` and `task_pid_nr_ns()`

To translate `nr` from `src_ns` to `dst_ns`, the kernel resolves `nr` to `struct pid` via `find_pid_ns(nr, src_ns)` (`kernel/pid.c`), or retrieves a task's `struct pid` via `task_pid_nr_ns()` / `__task_pid_nr_ns()` (`kernel/pid.c`, `include/linux/sched.h`) under `rcu_read_lock()`. `pid_nr_ns(pid, ns)` checks `pid && ns->level <= pid->level`, inspects `upid = &pid->numbers[ns->level]`, confirms `upid->ns == ns`, and returns `upid->nr` (or `0` otherwise).
