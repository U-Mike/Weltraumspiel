#!/usr/bin/env python3
"""Schreibt Befehle fuer Androids Werkzeug "hid": ein Controller, der sich wie ein
Xbox One S ueber Bluetooth meldet und nacheinander jede Achse und jeden Knopf bewegt."""
import json

# Sticks X Y Z Rz, Abzuege Bremse und Gas, Steuerkreuz, 15 Knoepfe. Alles auf 8 oder 16 Bit vereinfacht.
BESCHREIBUNG = bytes.fromhex(
    "0501 0905 a101 8501"
    "0901 a100 0930 0931 1500 27ffff0000 9502 7510 8102 c0"
    "0901 a100 0932 0935 1500 27ffff0000 9502 7510 8102 c0"
    "0502 09c5 09c4 1500 26ff03 9502 7510 8102"
    "0501 0939 1501 2508 3500 463b01 6614 00 7504 9501 8142 7504 9501 1500 2500 3500 4500 6500 8103"
    "0509 1901 290f 1500 2501 7501 950f 8102 1500 2500 7501 9501 8103"
    "c0".replace(" ", ""))
MITTE = 0x8000


def bericht(lx=MITTE, ly=MITTE, rx=MITTE, ry=MITTE, lt=0, rt=0, hut=0, knopf=0):
    b = [1]
    for w in (lx, ly, rx, ry, lt, rt):
        b += [w & 255, w >> 8]
    b.append(hut)
    k = 1 << (knopf - 1) if knopf else 0
    return b + [k & 255, k >> 8]


def befehl(**k):
    print(json.dumps({"id": 1, **k}))


befehl(command="register", name="Xbox Wireless Controller", vid=0x045E, pid=0x02FD, bus="bluetooth", descriptor=list(BESCHREIBUNG))
befehl(command="delay", duration=3000)
# Knoepfe nach der Zaehlung des echten Geraets: 1 A, 7 LB, 8 RB. Hut: 1 oben.
for b in ({"lx": 0xFFFF}, {"ly": 0}, {"ly": 0xFFFF}, {"rx": 0xFFFF}, {"ry": 0}, {"lt": 1023}, {"rt": 1023},
          {"knopf": 7}, {"knopf": 8}, {"hut": 1}, {"knopf": 1}):
    for r in (bericht(**b), bericht()):
        befehl(command="report", report=r)
        befehl(command="delay", duration=1000)
befehl(command="delay", duration=2000)
