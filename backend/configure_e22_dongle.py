#!/usr/bin/env python3
"""
Headless Ubuntu Server CLI tool for EBYTE E22-900T22S USB LoRa Dongles.

Jumper Positions on the Blue USB LoRa Dongle (top-left M0 / M1 pins):
  - Mode 2 (Configuration, --read / --configure):
      Remove M1 jumper, keep M0 jumper ON  (M1 = 1, M0 = 0)
  - Mode 0 (Normal Transparent RX/TX, --monitor / pooping_backend.py):
      Keep BOTH M0 and M1 jumpers ON       (M1 = 0, M0 = 0)

Always keep the 2x yellow UART jumpers in USRX<->LOTX and USTX<->LORX position.
"""

import argparse
import sys
import time
from datetime import datetime, timezone

BAUD_MAP = {
    0: 1200,
    1: 2400,
    2: 4800,
    3: 9600,
    4: 19200,
    5: 38400,
    6: 57600,
    7: 115200,
}

PARITY_MAP = {
    0: "8N1",
    1: "8O1",
    2: "8E1",
    3: "8N1",
}

AIR_RATE_MAP = {
    0: "0.3 kbps",
    1: "1.2 kbps",
    2: "2.4 kbps",
    3: "4.8 kbps",
    4: "9.6 kbps",
    5: "19.2 kbps",
    6: "38.4 kbps",
    7: "62.5 kbps",
}

AIR_RATE_CODE = {
    "0.3k": 0,
    "1.2k": 1,
    "2.4k": 2,
    "4.8k": 3,
    "9.6k": 4,
    "19.2k": 5,
    "38.4k": 6,
    "62.5k": 7,
}

SUBPACKET_MAP = {0: "240 B", 1: "128 B", 2: "64 B", 3: "32 B"}
TX_POWER_MAP = {0: "22 dBm", 1: "17 dBm", 2: "13 dBm", 3: "10 dBm"}


def build_write_command(
    channel: int = 18,
    air_rate: str = "2.4k",
    addh: int = 0x00,
    addl: int = 0x00,
    netid: int = 0x00,
    fixed_mode: bool = False,
    rssi_byte: bool = False,
) -> bytes:
    """Build E22-900T22S permanent EEPROM write command (C0 00 07 <7 reg bytes>)."""
    if not (0 <= channel <= 83):
        raise ValueError(f"Channel must be 0..83 (got {channel})")
    if air_rate not in AIR_RATE_CODE:
        raise ValueError(f"Unsupported air_rate '{air_rate}', choose from {sorted(AIR_RATE_CODE)}")

    # REG0 (0x03): 9600 bps (011) | 8N1 (00) | air_rate [2:0] -> 0x62 for 2.4k
    reg0 = (0b011 << 5) | (0b00 << 3) | AIR_RATE_CODE[air_rate]
    # REG1 (0x04): 240B subpacket (00) | env RSSI off (0) | reserved (00) | sw mode off (0) | 22dBm (00)
    reg1 = 0x00
    # REG2 (0x05): Channel (Freq = 850.125 + CH * 1.0 MHz -> CH 18 = 0x12 = 868.125 MHz)
    reg2 = channel & 0xFF
    # REG3 (0x06): RSSI byte [7] | Fixed/Transparent [6] | Repeater [5]=0 | LBT [4]=0 | WOR [3:0]=0011 (2000ms)
    reg3 = ((1 if rssi_byte else 0) << 7) | ((1 if fixed_mode else 0) << 6) | 0x03

    return bytes([0xC0, 0x00, 0x07, addh & 0xFF, addl & 0xFF, netid & 0xFF, reg0, reg1, reg2, reg3])


def decode_registers(reply: bytes) -> dict:
    """Decode E22-900T22S 10-byte C1 reply (C1 00 07 <7 reg bytes>)."""
    if len(reply) < 10 or reply[0] != 0xC1 or reply[1] != 0x00 or reply[2] < 7:
        raise ValueError(f"Unexpected E22 reply ({len(reply)} bytes): {reply.hex(' ').upper()}")

    addh, addl, netid, reg0, reg1, reg2, reg3 = reply[3:10]
    baud_code = (reg0 >> 5) & 0x07
    parity_code = (reg0 >> 3) & 0x03
    air_code = reg0 & 0x07
    subpkt_code = (reg1 >> 6) & 0x03
    pwr_code = reg1 & 0x03

    return {
        "addh": addh,
        "addl": addl,
        "netid": netid,
        "uart_baud": BAUD_MAP.get(baud_code, -1),
        "uart_parity": PARITY_MAP.get(parity_code, "?"),
        "air_rate": AIR_RATE_MAP.get(air_code, "?"),
        "subpacket": SUBPACKET_MAP.get(subpkt_code, "?"),
        "tx_power": TX_POWER_MAP.get(pwr_code, "?"),
        "channel": reg2,
        "frequency_mhz": round(850.125 + reg2 * 1.0, 3),
        "mode": "Fixed" if ((reg3 >> 6) & 0x01) else "Transparent",
        "rssi_byte": bool((reg3 >> 7) & 0x01),
        "raw_hex": reply[:10].hex(" ").upper(),
    }


def print_decoded(cfg: dict) -> None:
    print(f"  Raw reply   : {cfg['raw_hex']}")
    print(f"  Address     : ADDH=0x{cfg['addh']:02X}  ADDL=0x{cfg['addl']:02X}  NETID=0x{cfg['netid']:02X}")
    print(f"  UART        : {cfg['uart_baud']} bps, {cfg['uart_parity']}")
    print(f"  Air Rate    : {cfg['air_rate']}  (Subpacket: {cfg['subpacket']}, Power: {cfg['tx_power']})")
    print(f"  Channel     : CH {cfg['channel']} (0x{cfg['channel']:02X}) -> {cfg['frequency_mhz']:.3f} MHz")
    print(f"  TX/RX Mode  : {cfg['mode']}  (RSSI byte: {'ON' if cfg['rssi_byte'] else 'OFF'})")


def main() -> int:
    parser = argparse.ArgumentParser(description="Configure & monitor an EBYTE E22-900T22S USB LoRa dongle on Ubuntu Server.")
    parser.add_argument("port", help="Serial port path (e.g. /dev/ttyUSB0 or /dev/serial/by-id/...)")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--read", action="store_true", help="Read current E22 registers (Mode 2: M1 jumper OFF, M0 ON)")
    group.add_argument("--configure", action="store_true", help="Write PooPing config to E22 EEPROM (Mode 2: M1 OFF, M0 ON)")
    group.add_argument("--monitor", action="store_true", help="Monitor live incoming packets (Mode 0: M0 & M1 both ON)")
    parser.add_argument("--channel", type=int, default=18, help="RF channel 0..83 (default 18 = 868.125 MHz)")
    parser.add_argument("--air-rate", default="2.4k", choices=sorted(AIR_RATE_CODE), help="E22 air data rate (default 2.4k)")
    args = parser.parse_args()

    try:
        import serial
    except ImportError:
        print("Error: pyserial is not installed. Run: pip install pyserial", file=sys.stderr)
        return 1

    if args.monitor:
        print(f"Listening on {args.port} at 9600 8N1 (ensure BOTH M0 & M1 jumpers are ON)... Press Ctrl+C to stop.")
        with serial.Serial(args.port, 9600, timeout=0.5) as ser:
            try:
                while True:
                    data = ser.read(256)
                    if data:
                        ts = datetime.now(timezone.utc).strftime("%H:%M:%S")
                        text = data.decode("utf-8", errors="replace").strip()
                        print(f"[{ts} UTC] ({len(data):2d} B) HEX: {data.hex(' ').upper()} | TEXT: {text}")
            except KeyboardInterrupt:
                print("\nStopped.")
        return 0

    with serial.Serial(args.port, 9600, timeout=1.5) as ser:
        ser.reset_input_buffer()
        time.sleep(0.1)

        if args.read:
            cmd = bytes([0xC1, 0x00, 0x07])
            print(f"Sending READ ({cmd.hex(' ').upper()}) on {args.port}...")
            ser.write(cmd)
            ser.flush()
            reply = ser.read(16)
            if not reply:
                print("No reply! Verify M1 jumper is REMOVED and M0 jumper is ON (Mode 2: Config Mode).", file=sys.stderr)
                return 2
            print("Current E22-900T22S Configuration:")
            print_decoded(decode_registers(reply))
            return 0

        if args.configure:
            cmd = build_write_command(channel=args.channel, air_rate=args.air_rate)
            print(f"Sending WRITE ({cmd.hex(' ').upper()}) on {args.port}...")
            ser.write(cmd)
            ser.flush()
            reply = ser.read(16)
            if not reply:
                print("No reply! Verify M1 jumper is REMOVED and M0 jumper is ON (Mode 2: Config Mode).", file=sys.stderr)
                return 2
            cfg = decode_registers(reply)
            expected_payload = cmd[3:10]
            if reply[3:10] != expected_payload:
                print(f"Warning: reply payload {reply[3:10].hex(' ')} != written {expected_payload.hex(' ')}", file=sys.stderr)
                return 3
            print("SUCCESS! E22-900T22S EEPROM programmed:")
            print_decoded(cfg)
            print("\nNext step: Reinstall the M1 black jumper (so BOTH M0 & M1 are ON = Mode 0) and unplug/replug USB.")
            return 0

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
