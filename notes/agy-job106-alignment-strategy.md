# Strategy for Landing `(inner PID - outer TGID) mod 4096 == 0` Without Overshooting

## 1. Problem Model and Failure Mode

Let:

$$g = (\text{inner PID} - \text{outer TGID}) \bmod 4096, \quad g \in \{0, 1, \dots, 4095\}$$

Each full relaunch of the 32-bit Chromium page advances the allocation offset such that $g$ decreases by a noisy coarse step:

$$g_{n+1} = (g_n - \Delta_n) \bmod 4096, \quad \Delta_n \in [\Delta_{\min}, \Delta_{\max}] \approx [15, 30]$$

**Why naive relaunching overshoots:**
- While $g > \Delta_{\max}$ (i.e., $g > 30$), a relaunch cannot wrap past $0$.
- Once $g \le 30$, another full relaunch has a high probability of stepping past $0$ into $[4066, 4095]$ (100% overshoot if $g < 15$, and roughly $\frac{15}{16}$ failure even inside $[15, 30]$).
- Because Linux PID allocation is strictly monotonic modulo `pid_max`, overshooting $0$ forces waiting through another $\sim 4096$ PIDs ($\approx 4096 / 22.5 \approx 182$ relaunches) before approaching $0$ again.

**Wraparound caveat (`pid_max`):** On 32-bit ARM Linux, `/proc/sys/kernel/pid_max` is commonly `32768` ($8 \times 4096$). Although `32768` is divisible by `4096`, Linux skips reserved low PIDs (`0..300`) when wrapping from `32768` back to `301`, introducing a sudden offset jump of $\sim 301 \bmod 4096$. Avoid crossing `pid_max` during the final approach.

---

## 2. Practical Strategy: Coarse-to-Fine Control Loop

The core principle is **two-phase stepping with a strict no-overshoot guard**: use fast, coarse page relaunches only while $g$ is safely above $\Delta_{\max}$, then switch to smaller, low-variance external actions inside the final window.

### Step 1: Calibrate Step Sizes and Reduce Variance
Before approaching $0$, measure $\Delta$ across 10–20 baseline relaunches to determine the exact empirical bounds $(\Delta_{\min}, \Delta_{\max})$ and most frequent step (mode $\Delta^*$).
- Minimize background noise from outside the page (close unrelated tabs/apps, pause background timers/sync, use deterministic/cached loads) so $\Delta$ clusters tightly rather than spanning the full $15\text{--}30$ range.
- Catalog any lighter external actions available in your environment (e.g., loading `about:blank` or a minimal static page, toggling a single helper/tab, or spawning a single host process/thread in the outer PID namespace) and measure their step sizes $\Delta_{\text{fine}}$.

### Step 2: Coarse Approach (Safe Zone)
Define a safety margin $M$ (e.g., $M = 5\text{--}10$ to absorb rare $\Delta > 30$ outliers, giving threshold $T = \Delta_{\max} + M \approx 35\text{--}40$).
- While $g > T$: relaunch the Chromium page and re-measure $g$.
- Stop coarse relaunches as soon as $g \le T$.

### Step 3: Fine Convergence (Final Window $0 < g \le T$)
Once $g \le T$, **do not issue another full page relaunch**. Choose the finest external action available that keeps the maximum possible step $\le g$:

1. **Best case — Unit-step outer PID adjustments ($\Delta_{\text{fine}} = 1$):**
   - If `outer TGID` advances with outer-namespace process/thread creation independently of a page relaunch, spawn one lightweight process or thread in the outer PID namespace at a time (without touching the inner namespace).
   - Each outer spawn increments `outer TGID` by $1$ without advancing `inner PID`, decrementing $g$ by $1$ deterministically until $g = 0$.

2. **Browser-level smaller actions ($\Delta_{\text{fine}} \in [1, 14]$):**
   - If host process spawning does not affect `outer TGID` directly (for example, `outer TGID` is only reassigned when a Chromium component launches), substitute a minimal external browser action with a smaller thread/process footprint (such as opening/navigating a lightweight `about:blank` or minimal page, or cycling a single lightweight renderer/utility task) so that $\Delta_{\text{fine,max}} \le g$.
   - Repeat the smallest safe action whose worst-case step $\le g$, re-measuring $g$ after each step.

3. **Fallback if `outer TGID` only advances on full relaunch and $\Delta_{\min} \ge 15$ cannot be reduced:**
   - **Avoid the dead zone $(0, \Delta_{\min})$:** When approaching $T$, aim to enter the launch window near $\Delta^*$ (the empirical mode of $\Delta$) rather than letting $g$ fall below $\Delta_{\min}$.
   - **Outer PID padding:** If you can advance the outer PID counter by $k \ge 0$ before the final relaunch (shifting the next step from $\Delta$ to $\Delta + k$), stop coarse relaunches while $g \ge \Delta^*$, set $k = g - \Delta^*$, and perform the final relaunch. Because the relaunch's intrinsic variance ($\Delta - \Delta^*$) remains, reducing Chromium startup jitter in Step 1 is critical to maximize single-pass success.
   - **Asymmetric step-back (if available):** If any external action advances `inner PID` more than `outer TGID` (increasing $g$), use it to lift $g$ out of $(0, \Delta_{\min})$ back above $\Delta^*$ instead of wrapping around `4096`.

---

## 3. Summary Decision Procedure

```text
1. Calibrate: measure (Delta_min, Delta_max, Delta_mode) for full relaunches
              and smaller external actions; minimize background noise.
2. Check wraparound: verify neither PID counter is within ~50 of pid_max.
3. Loop:
   - Measure current g = (inner_PID - outer_TGID) mod 4096
   - If g == 0:
       STOP (target reached)
   - Else if g > Delta_max + margin:
       Perform coarse page relaunch
   - Else (0 < g <= Delta_max + margin):
       Pick the largest external action with step_max <= g
       (ideally unit outer-namespace spawn with step == 1)
       Execute once and re-measure g
```
