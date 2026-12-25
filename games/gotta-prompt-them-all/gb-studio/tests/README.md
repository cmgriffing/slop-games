# Emulator checks

Run these from the project root with Python, Pillow and PyBoy 2.x installed. Each script creates a private temporary copy of the game and sends controller inputs. Neither script writes to your game save.

    python tests/campaign.py
    python tests/recovery.py

The campaign script reads the live background tilemap to choose options and samples the framebuffer for the current highlight. It tests the route, an image-output rejection, model purchases and swaps, both plan tiers, skill selection, overage and both rivals. The recovery check closes the emulator completely, reopens its battery-backed save, verifies an unsaved purchase rolls back after bankruptcy, and boots again at the SoMa café.

These are timed regression routes for the bundled .gbc. Changes to the map, dialogue, balance, input timing or emulator may require new button sequences. A loss in another run is possible by design.
