# PlayStation button prompts in games

1. **Turn off Steam Input for PlayStation controllers** (Settings → Controller → PlayStation
   controller support: *Disabled*). Then games that read the controller directly see a real DualSense.
   If your Steam version has no such toggle, the setting is `controller_ps_support` (0 disabled,
   1 when needed, 2 enabled).
2. **Proton games that still show Xbox buttons:** Proton presents an XInput (Xbox) pad by default.
   Add this launch option so the game sees the DualSense over HID:

   ```
   PROTON_ENABLE_HIDRAW=1 %command%
   ```

   (The DualSense "Create" button is what PS4 called "Share".)
