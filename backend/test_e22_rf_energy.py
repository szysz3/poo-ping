#!/usr/bin/env python3
"""
RF Energy / Ambient RSSI Test for EBYTE E22-900T22S USB LoRa Dongle.

Uses the E22-900T22S built-in Ambient Channel Noise RSSI command (C0 C1 C2 C3 00 01)
to detect raw 868.125 MHz RF transmissions from the Feather 32u4 RFM95 node — even
though Ebyte's closed UART firmware rejects raw SX1276/RFM95 LoRa packet framing.

Two-step usage on Ubuntu Server:
  Step 1 (Mode 2: M1 jumper OFF, M0 jumper ON):
      /tmp/pooping-dev/bin/python backend/test_e22_rf_energy.py /dev/ttyUSB0 --enable-rssi

  Step 2 (Mode 0: put M1 jumper BACK ON, unplug & replug USB, place Feather ~20cm away):
      /tmp/pooping-dev/bin/python backend/test_e22_rf_energy.py /dev/ttyUSB0 --scan
"""

import argparse
import statistics
import sys
import time
from datetime import datetime, timezone


def raw_to_dbm(raw: int) -> int:
    """Convert E22-900T22S ambient noise RSSI byte to dBm: dBm = -(256 - raw)."""
    return -(256 - (raw & 0xFF))


def enable_rssi(port: str, baud: int) -> int:
    import serial

    with serial.Serial(port, baud, timeout=1.5) as ser:
        ser.reset_input_buffer()
        time.sleep(0.1)

        # Read current 7 config registers first to verify channel & preserve existing REG1 bits
        ser.write(bytes([0xC1, 0x00, 0x07]))
        ser.flush()
        reply = ser.read(16)
        if len(reply) < 10 or reply[0] != 0xC1:
            print(
                f"ERROR: No valid config reply from {port} (got: {reply.hex(' ').upper() or 'nothing'}).\n"
                "Make sure M1 black jumper is OFF and M0 black jumper is ON (Mode 2: Config Mode).",
                file=sys.stderr,
            )
            return 2

        reg1 = reply[7]
        channel = reply[8]
        freq_mhz = 850.125 + channel * 1.0
        print(f"Current Channel : CH {channel} (0x{channel:02X}) -> {freq_mhz:.3f} MHz")
        if channel != 18:
            print(
                "WARNING: Dongle is NOT on CH 18 (868.125 MHz)!\n"
                "Run `backend/configure_e22_dongle.py /dev/ttyUSB0 --configure` first, then re-run --enable-rssi.",
                file=sys.stderr,
            )

        new_reg1 = reg1 | 0x20  # Bit 5 = Enable Ambient Noise RSSI
        cmd = bytes([0xC0, 0x04, 0x01, new_reg1])
        print(f"Enabling Ambient RSSI (REG1: 0x{reg1:02X} -> 0x{new_reg1:02X}, cmd: {cmd.hex(' ').upper()})...")
        ser.reset_input_buffer()
        ser.write(cmd)
        ser.flush()
        wreply = ser.read(16)
        if len(wreply) < 4 or wreply[:4] != bytes([0xC1, 0x04, 0x01, new_reg1]):
            print(
                f"ERROR: Unexpected write reply: {wreply.hex(' ').upper() or 'nothing'}",
                file=sys.stderr,
            )
            return 3

        print(f"SUCCESS! Reply: {wreply[:4].hex(' ').upper()}")
        print(
            "\nNext step:\n"
            "  1. Unplug the blue dongle, REINSTALL the M1 black jumper (both M0 & M1 ON = Mode 0), and plug USB back in.\n"
            "  2. Place your running Feather ~20-30 cm from the dongle antenna and run:\n"
            f"     {sys.executable} backend/test_e22_rf_energy.py {port} --scan"
        )
        return 0


def scan_rf(port: str, baud: int, threshold: int, interval: float) -> int:
    import serial

    cmd = bytes([0xC0, 0xC1, 0xC2, 0xC3, 0x00, 0x01])
    print(f"Scanning 868.125 MHz ambient RF energy on {port} (Ctrl+C to stop)...")
    print("Watch your Feather's red TX LED — spikes should appear every ~7 seconds right when it blinks.\n")

    with serial.Serial(port, baud, timeout=0.2) as ser:
        warmup: list[int] = []
        baseline: int | None = None
        last_print = 0.0
        peak_dbm = -200
        spike_count = 0
        no_reply_since = time.time()
        warned_no_reply = False

        try:
            while True:
                ser.reset_input_buffer()
                ser.write(cmd)
                ser.flush()
                reply = ser.read(4)
                now = time.time()

                if len(reply) == 4 and reply[0] == 0xC1 and reply[1] == 0x00 and reply[2] == 0x01:
                    no_reply_since = now
                    warned_no_reply = False
                    raw = reply[3]
                    dbm = raw_to_dbm(raw)
                    if dbm > peak_dbm:
                        peak_dbm = dbm

                    if baseline is None:
                        warmup.append(raw)
                        if len(warmup) >= 10:
                            baseline = int(statistics.median(warmup))
                            base_dbm = raw_to_dbm(baseline)
                            print(f"[Baseline calibrated: raw=0x{baseline:02X} ({base_dbm} dBm), spike threshold=+/-{threshold}]\n")
                        time.sleep(interval)
                        continue

                    delta = raw - baseline
                    is_spike = abs(delta) >= threshold
                    if is_spike or (now - last_print >= 1.0):
                        ts = datetime.now(timezone.utc).strftime("%H:%M:%S.%f")[:-3]
                        bar = "#" * max(0, min(50, (dbm + 130) // 2))
                        if is_spike:
                            spike_count += 1
                            tag = f"  <--- RF SPIKE #{spike_count} (delta {delta:+d} dB)!"
                        else:
                            tag = "  (quiet noise floor)"
                        print(f"[{ts}] raw=0x{raw:02X}  {dbm:4d} dBm  (peak {peak_dbm:4d})  |{bar:<40}|{tag}")
                        last_print = now
                else:
                    if not warned_no_reply and (now - no_reply_since >= 2.5):
                        print(
                            "No RSSI reply yet! Check:\n"
                            "  1. Did you run `--enable-rssi` first (with M1 OFF)?\n"
                            "  2. Are BOTH M0 and M1 black jumpers installed now (Mode 0)?\n"
                            "  3. Did you unplug & replug USB after reinstalling M1?\n",
                            file=sys.stderr,
                        )
                        warned_no_reply = True

                time.sleep(interval)
        except KeyboardInterrupt:
            print(f"\nStopped. Peak observed: {peak_dbm} dBm, total RF spikes detected: {spike_count}.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Test whether the Feather 32u4 RFM95 antenna radiates 868.125 MHz RF using the E22-900T22S RSSI meter."
    )
    parser.add_argument("port", nargs="?", default="/dev/ttyUSB0", help="Serial port (default: /dev/ttyUSB0)")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--enable-rssi", action="store_true", help="Step 1 (Mode 2: M1 OFF, M0 ON): enable E22 ambient RSSI")
    group.add_argument("--scan", action="store_true", help="Step 2 (Mode 0: M0 & M1 ON): scan live 868.125 MHz RF energy")
    parser.add_argument("--baud", type=int, default=9600, help="UART baud rate (default: 9600)")
    parser.add_argument("--threshold", type=int, default=6, help="Raw RSSI delta to flag as an RF spike (default: 6)")
    parser.add_argument("--interval", type=float, default=0.05, help="Poll interval in seconds (default: 0.05)")
    args = parser.parse_args()

    try:
        import serial  # noqa: F401
    except ImportError:
        print("Error: pyserial is not installed. Run with /tmp/pooping-dev/bin/python", file=sys.stderr)
        return 1

    if args.enable_rssi:
        return enable_rssi(args.port, args.baud)
    return scan_rf(args.port, args.baud, args.threshold, args.interval)


if __name__ == "__main__":
    raise SystemExit(main())
