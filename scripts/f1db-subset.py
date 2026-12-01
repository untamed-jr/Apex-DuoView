#!/usr/bin/env python3
"""Build the bundled race-history index (RaceHistory.json) from an F1DB checkout.

Usage (from the repository root; -I keeps the downloaded data from injecting code):
    python3 -I scripts/f1db-subset.py --f1db <clone> --out <file> [--circuits id,id,...]

Data: F1DB, https://github.com/f1db/f1db, licence CC BY 4.0 (credit: "F1DB").
The clone must be at PINNED_COMMIT; any other commit is refused.
"""
import argparse
import json
import math
import os
import re
import subprocess
import sys
import xml.etree.ElementTree as ET

# F1DB, https://github.com/f1db/f1db, CC BY 4.0. Pinned so the output is reproducible.
PINNED_COMMIT = "4e06358bab6493eec219e9479283cced5f40c8e3"
SOURCE = {"name": "F1DB", "licence": "CC BY 4.0", "url": "https://github.com/f1db/f1db",
          "commit": PINNED_COMMIT}
FIRST_SEASON = 1981
MAX_BYTES = 1_048_576
SEGMENTS = 8          # segments per curve or arc
RDP_EPSILON = 0.5     # SVG units
MAX_POINTS = 200


def fail(message):
    print(message, file=sys.stderr)
    sys.exit(1)


# ---------------------------------------------------------------- YAML

def load_yaml(f):
    """Every scalar stays a string (dates, times and lap times must not be re-typed)."""
    try:
        import yaml
    except ImportError:
        fail("needs PyYAML (pip install pyyaml)")
    return yaml.load(f, Loader=yaml.BaseLoader)


def read_yaml(path):
    with open(path, encoding="utf-8") as f:
        return load_yaml(f)


# ---------------------------------------------------------------- SVG path flattening

_TOKEN = re.compile(r"\s*,?\s*([MmLlHhVvCcSsQqTtAaZz]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)")
_NUMBER = re.compile(r"\s*,?\s*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)")
_FLAG = re.compile(r"\s*,?\s*([01])")


def _arc_points(p0, rx, ry, phi_deg, large, sweep, p1):
    """W3C endpoint-to-centre conversion; SEGMENTS points after p0, the last one exactly p1."""
    x1, y1 = p0
    x2, y2 = p1
    if (x1, y1) == (x2, y2):
        return []
    rx, ry = abs(rx), abs(ry)
    if rx == 0 or ry == 0:
        return [p1]
    phi = math.radians(phi_deg % 360)
    cp, sp = math.cos(phi), math.sin(phi)
    dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
    x1p, y1p = cp * dx + sp * dy, -sp * dx + cp * dy
    lam = x1p ** 2 / rx ** 2 + y1p ** 2 / ry ** 2
    if lam > 1:
        s = math.sqrt(lam)
        rx, ry = rx * s, ry * s
    num = rx ** 2 * ry ** 2 - rx ** 2 * y1p ** 2 - ry ** 2 * x1p ** 2
    den = rx ** 2 * y1p ** 2 + ry ** 2 * x1p ** 2
    coef = math.sqrt(max(0.0, num / den)) if den else 0.0
    if large == sweep:
        coef = -coef
    cxp, cyp = coef * rx * y1p / ry, -coef * ry * x1p / rx
    cx = cp * cxp - sp * cyp + (x1 + x2) / 2
    cy = sp * cxp + cp * cyp + (y1 + y2) / 2

    def ang(ux, uy, vx, vy):
        return math.atan2(ux * vy - uy * vx, ux * vx + uy * vy)

    th1 = ang(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
    dth = ang((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry)
    if not sweep and dth > 0:
        dth -= 2 * math.pi
    elif sweep and dth < 0:
        dth += 2 * math.pi
    out = []
    for i in range(1, SEGMENTS + 1):
        if i == SEGMENTS:
            out.append(p1)
            break
        t = th1 + dth * i / SEGMENTS
        ex, ey = rx * math.cos(t), ry * math.sin(t)
        out.append((cp * ex - sp * ey + cx, sp * ex + cp * ey + cy))
    return out


def flatten_path(d):
    """SVG path data -> list of subpaths, each a list of (x, y). Curves become SEGMENTS segments."""
    pos = 0
    subpaths = []
    cur = None
    point = (0.0, 0.0)
    start = (0.0, 0.0)
    last_cubic = None   # second control point of the previous C/S
    last_quad = None    # control point of the previous Q/T
    cmd = None

    def number():
        nonlocal pos
        m = _NUMBER.match(d, pos)
        if not m:
            fail(f"bad path data near: {d[pos:pos + 20]!r}")
        pos = m.end()
        return float(m.group(1))

    def flag():
        nonlocal pos
        m = _FLAG.match(d, pos)
        if not m:
            fail(f"bad arc flag near: {d[pos:pos + 20]!r}")
        pos = m.end()
        return m.group(1) == "1"

    def begin(p):
        nonlocal cur
        cur = [p]
        subpaths.append(cur)

    while True:
        m = _TOKEN.match(d, pos)
        if not m:
            if d[pos:].strip():
                fail(f"bad path data near: {d[pos:pos + 20]!r}")
            break
        tok = m.group(1)
        if tok.isalpha():
            cmd = tok
            pos = m.end()
            if cmd in "Zz":
                if cur is not None:
                    cur.append(start)
                point = start
                last_cubic = last_quad = None
                cur = None
                continue
        elif cmd is None or cmd in "Zz":
            fail("path data starts without a command")
        elif cmd == "M":
            cmd = "L"
        elif cmd == "m":
            cmd = "l"
        rel = cmd.islower()
        c = cmd.lower()
        x0, y0 = point
        if c == "m":
            x, y = number(), number()
            p = (x0 + x, y0 + y) if rel else (x, y)
            begin(p)
            start = p
            point = p
            last_cubic = last_quad = None
            continue
        if cur is None:        # drawing after a close starts a new subpath at the start point
            begin(point)
            start = point
        if c in ("l", "h", "v"):
            if c == "l":
                x, y = number(), number()
                p = (x0 + x, y0 + y) if rel else (x, y)
            elif c == "h":
                x = number()
                p = (x0 + x if rel else x, y0)
            else:
                y = number()
                p = (x0, y0 + y if rel else y)
            cur.append(p)
            point = p
            last_cubic = last_quad = None
        elif c in ("c", "s"):
            if c == "c":
                v = [number() for _ in range(6)]
                if rel:
                    v = [v[0] + x0, v[1] + y0, v[2] + x0, v[3] + y0, v[4] + x0, v[5] + y0]
                p1, p2, p3 = (v[0], v[1]), (v[2], v[3]), (v[4], v[5])
            else:
                v = [number() for _ in range(4)]
                if rel:
                    v = [v[0] + x0, v[1] + y0, v[2] + x0, v[3] + y0]
                p1 = (2 * x0 - last_cubic[0], 2 * y0 - last_cubic[1]) if last_cubic else (x0, y0)
                p2, p3 = (v[0], v[1]), (v[2], v[3])
            for i in range(1, SEGMENTS + 1):
                t = i / SEGMENTS
                u = 1 - t
                cur.append((u ** 3 * x0 + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t ** 3 * p3[0],
                            u ** 3 * y0 + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t ** 3 * p3[1]))
            cur[-1] = p3
            point = p3
            last_cubic, last_quad = p2, None
        elif c in ("q", "t"):
            if c == "q":
                v = [number() for _ in range(4)]
                if rel:
                    v = [v[0] + x0, v[1] + y0, v[2] + x0, v[3] + y0]
                p1, p2 = (v[0], v[1]), (v[2], v[3])
            else:
                v = [number() for _ in range(2)]
                if rel:
                    v = [v[0] + x0, v[1] + y0]
                p1 = (2 * x0 - last_quad[0], 2 * y0 - last_quad[1]) if last_quad else (x0, y0)
                p2 = (v[0], v[1])
            for i in range(1, SEGMENTS + 1):
                t = i / SEGMENTS
                u = 1 - t
                cur.append((u * u * x0 + 2 * u * t * p1[0] + t * t * p2[0],
                            u * u * y0 + 2 * u * t * p1[1] + t * t * p2[1]))
            cur[-1] = p2
            point = p2
            last_quad, last_cubic = p1, None
        elif c == "a":
            rx, ry, phi = number(), number(), number()
            large, sweep = flag(), flag()
            x, y = number(), number()
            p = (x0 + x, y0 + y) if rel else (x, y)
            cur.extend(_arc_points(point, rx, ry, phi, large, sweep, p))
            point = p
            last_cubic = last_quad = None
    return [s for s in subpaths if len(s) > 1]


def _length(pts):
    return sum(math.dist(a, b) for a, b in zip(pts, pts[1:]))


def longest_subpath(subpaths):
    return max(subpaths, key=_length)


def _rdp(pts, eps):
    """Ramer-Douglas-Peucker, iterative, keeps both ends."""
    keep = [False] * len(pts)
    keep[0] = keep[-1] = True
    stack = [(0, len(pts) - 1)]
    while stack:
        lo, hi = stack.pop()
        if hi <= lo + 1:
            continue
        (ax, ay), (bx, by) = pts[lo], pts[hi]
        dx, dy = bx - ax, by - ay
        norm = math.hypot(dx, dy)
        best, idx = -1.0, lo
        for i in range(lo + 1, hi):
            px, py = pts[i]
            dist = math.hypot(px - ax, py - ay) if norm == 0 else abs(dx * (ay - py) - dy * (ax - px)) / norm
            if dist > best:
                best, idx = dist, i
        if best > eps:
            keep[idx] = True
            stack.append((lo, idx))
            stack.append((idx, hi))
    return [p for p, k in zip(pts, keep) if k]


def simplify(pts, eps=RDP_EPSILON, max_points=MAX_POINTS):
    out = _rdp(pts, eps)
    while len(out) > max_points:
        eps *= 1.1
        out = _rdp(pts, eps)
    return out


def normalise(pts):
    """Shift to the origin, scale so the larger side is 1 (y stays down), round to 3 decimals,
    drop a closing point equal to the first."""
    minx = min(p[0] for p in pts)
    miny = min(p[1] for p in pts)
    side = max(max(p[0] for p in pts) - minx, max(p[1] for p in pts) - miny)
    if side == 0:
        fail("degenerate drawing")
    out = [[round((x - minx) / side, 3), round((y - miny) / side, 3)] for x, y in pts]
    if len(out) > 1 and out[-1] == out[0]:
        out.pop()
    return out


def _style(style):
    decls = {}
    for part in (style or "").split(";"):
        if ":" in part:
            k, v = part.split(":", 1)
            decls[k.strip()] = v.strip()
    return decls


_TRANSLATE = re.compile(r"\s*translate\(\s*[-+0-9.eE]+(?:[\s,]+[-+0-9.eE]+)?\s*\)\s*")


def outline_path_data(svg_text, layout_id):
    """Path data of the path whose style declares stroke: #000 (spaces optional), and its transform."""
    root = ET.fromstring(svg_text)
    for el in root.iter():
        if el.tag.rsplit("}", 1)[-1] != "path":
            continue
        if _style(el.get("style")).get("stroke") != "#000":
            continue
        d = el.get("d")
        if not d:
            continue
        transform = el.get("transform")
        if transform is not None and not _TRANSLATE.fullmatch(transform):
            fail(f"{layout_id}: unsupported transform {transform!r}")
        return d, transform
    fail(f"{layout_id}: no path with stroke: #000")


def layout_points(svg_path, layout_id):
    if not os.path.isfile(svg_path):
        fail(f"{layout_id}: missing drawing {svg_path}")
    with open(svg_path, encoding="utf-8") as f:
        d, _ = outline_path_data(f.read(), layout_id)   # a translate is removed by normalising
    subs = flatten_path(d)
    if not subs:
        fail(f"{layout_id}: empty drawing")
    out = normalise(simplify(longest_subpath(subs)))
    if len(out) < 3:
        fail(f"{layout_id}: drawing collapsed to {len(out)} points")
    return out


# ---------------------------------------------------------------- race data

def _val(v):
    return v if v not in (None, "") else None


def _p1(rows):
    for r in rows or []:
        if r.get("position") == "1":
            return r
    return None


def _int(v):
    v = _val(v)
    return int(v) if v is not None and re.fullmatch(r"\d+", v) else None


def build_result(race_rows, quali_rows, grid_rows, fastest_rows):
    """The result object, or None while the race has no winner."""
    winner = _p1(race_rows)
    if not winner or not _val(winner.get("driverId")):
        return None
    podium = []
    for pos in ("1", "2", "3"):
        row = next((r for r in race_rows if r.get("position") == pos), None)
        if row and _val(row.get("driverId")):
            podium.append({"driver": row["driverId"], "constructor": row.get("constructorId")})
    result = {"podium": podium}
    if _val(winner.get("time")):
        result["winnerTime"] = winner["time"]
    if _int(winner.get("laps")) is not None:
        result["winnerLaps"] = _int(winner["laps"])
    pole = _p1(quali_rows) or _p1(grid_rows)
    if pole and _val(pole.get("driverId")):
        result["pole"] = pole["driverId"]
    fl = _p1(fastest_rows)
    if fl and _val(fl.get("driverId")) and _val(fl.get("time")):
        result["fastestLap"] = {"driver": fl["driverId"], "time": fl["time"]}
    return result


def _opt(path):
    return read_yaml(path) if os.path.isfile(path) else []


def check_commit(clone):
    try:
        head = subprocess.run(["git", "-C", clone, "rev-parse", "HEAD"], capture_output=True,
                              text=True, check=True).stdout.strip()
    except (subprocess.CalledProcessError, OSError) as e:
        fail(f"cannot read the commit of {clone}: {e}")
    if head != PINNED_COMMIT:
        fail(f"refusing {head}: the clone must be at {PINNED_COMMIT}")
    check_clean(clone)


def check_clean(clone):
    """Refuses a clone with local changes (tracked or not): the output must be the pinned commit's."""
    try:
        status = subprocess.run(["git", "-C", clone, "status", "--porcelain"], capture_output=True,
                                text=True, check=True).stdout
    except (subprocess.CalledProcessError, OSError) as e:
        fail(f"cannot read the state of {clone}: {e}")
    if status.strip():
        fail(f"refusing {clone}: it has local changes; the clone must be clean at {PINNED_COMMIT}")


def check_entry(entry, where):
    """The app decodes every race's laps and each podium place's constructor as required: a race
    without either would make the whole file unreadable there, so it fails here instead."""
    if entry.get("laps") is None:
        fail(f"{where}: no laps")
    for place in entry.get("result", {}).get("podium", []):
        if not place.get("constructor"):
            fail(f"{where}: a podium place without a constructor")


def build(clone, only_circuits=None):
    data = os.path.join(clone, "src", "data")
    races, used_circuits = [], {}
    driver_ids, constructor_ids = set(), set()
    gp_names = {}
    seasons_dir = os.path.join(data, "seasons")
    for season in sorted(s for s in os.listdir(seasons_dir) if s.isdigit() and int(s) >= FIRST_SEASON):
        races_dir = os.path.join(seasons_dir, season, "races")
        for name in sorted(os.listdir(races_dir)):
            rdir = os.path.join(races_dir, name)
            race = read_yaml(os.path.join(rdir, "race.yml"))
            circuit, layout = race["circuitId"], race["circuitLayoutId"]
            if only_circuits and circuit not in only_circuits:
                continue
            gp = race["grandPrixId"]
            if gp not in gp_names:
                gp_names[gp] = read_yaml(os.path.join(data, "grands-prix", gp + ".yml"))["fullName"]
            entry = {"season": int(season), "round": int(race["round"]), "date": race["date"],
                     "grandPrix": gp_names[gp], "circuit": circuit, "layout": layout}
            if _int(race.get("laps")) is not None:
                entry["laps"] = _int(race["laps"])
            result = build_result(_opt(os.path.join(rdir, "race-results.yml")),
                                  _opt(os.path.join(rdir, "qualifying-results.yml")),
                                  _opt(os.path.join(rdir, "starting-grid-positions.yml")),
                                  _opt(os.path.join(rdir, "fastest-laps.yml")))
            if result:
                entry["result"] = result
                for p in result["podium"]:
                    driver_ids.add(p["driver"])
                    if p.get("constructor"):
                        constructor_ids.add(p["constructor"])
                if "pole" in result:
                    driver_ids.add(result["pole"])
                if "fastestLap" in result:
                    driver_ids.add(result["fastestLap"]["driver"])
            check_entry(entry, f"{season} {name}")
            races.append(entry)
            used_circuits.setdefault(circuit, set()).add(layout)
    races.sort(key=lambda r: (r["season"], r["round"]))

    drivers = {}
    for did in sorted(driver_ids):
        row = read_yaml(os.path.join(data, "drivers", did + ".yml"))
        drivers[did] = {"name": row["name"], "code": row.get("abbreviation") or ""}
    constructors = {cid: read_yaml(os.path.join(data, "constructors", cid + ".yml"))["name"]
                    for cid in sorted(constructor_ids)}

    countries = {}
    circuits = []
    for cid in sorted(used_circuits):
        row = read_yaml(os.path.join(data, "circuits", cid + ".yml"))
        ctry = row["countryId"]
        if ctry not in countries:
            countries[ctry] = read_yaml(os.path.join(data, "countries", ctry + ".yml"))["name"]
        layouts = []
        for lid in sorted(used_circuits[cid]):
            svg = os.path.join(clone, "src", "assets", "circuits", "black-outline", lid + ".svg")
            layouts.append({"id": lid, "points": layout_points(svg, lid)})
        circuits.append({"id": cid, "name": row["name"], "fullName": row.get("fullName") or row["name"],
                         "previousNames": row.get("previousNames") or [],
                         "place": row["placeName"], "country": countries[ctry], "layouts": layouts})
    return {"format": 1, "source": SOURCE, "firstSeason": FIRST_SEASON, "drivers": drivers,
            "constructors": constructors, "circuits": circuits, "races": races}


def main(argv=None):
    ap = argparse.ArgumentParser(description="Build the bundled race-history JSON from F1DB.")
    ap.add_argument("--f1db", required=True, help="F1DB clone at the pinned commit")
    ap.add_argument("--out", required=True)
    ap.add_argument("--circuits", help="comma-separated circuit ids (for the test sample)")
    args = ap.parse_args(argv)
    check_commit(args.f1db)
    only = set(args.circuits.split(",")) if args.circuits else None
    doc = build(args.f1db, only)
    if only and {c["id"] for c in doc["circuits"]} != only:
        fail(f"unknown circuit ids: {sorted(only - {c['id'] for c in doc['circuits']})}")
    blob = json.dumps(doc, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    if len(blob) > MAX_BYTES:
        fail(f"size: {len(blob)} is over {MAX_BYTES}")
    with open(args.out, "wb") as f:
        f.write(blob)
    layouts = sum(len(c["layouts"]) for c in doc["circuits"])
    print(f"size: {len(blob)}")
    print(f"races: {len(doc['races'])}")
    print(f"layouts: {layouts}")
    print(f"circuits: {len(doc['circuits'])}")


if __name__ == "__main__":
    main()
