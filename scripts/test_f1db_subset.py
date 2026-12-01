"""Tests for scripts/f1db-subset.py. Run: python3 -I scripts/test_f1db_subset.py"""
import importlib.util
import io
import math
import os
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)  # -I leaves the script's directory out

_spec = importlib.util.spec_from_file_location("f1db_subset", os.path.join(HERE, "f1db-subset.py"))
S = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(S)


def close(a, b, tol=1e-6):
    return abs(a[0] - b[0]) < tol and abs(a[1] - b[1]) < tol


class FlattenTests(unittest.TestCase):
    # Real command mix in F1DB: c l a M z L h s C Z m v q H A V S (no t).
    def test_relative_and_absolute_moves(self):
        sub = S.flatten_path("M10 10 l5 0 L20 20 h-5 V5 v2 z m3 3 l1 1")
        self.assertEqual(sub[0][0], (10, 10))
        self.assertEqual(sub[0][1], (15, 10))
        self.assertEqual(sub[0][2], (20, 20))
        self.assertEqual(sub[0][3], (15, 20))
        self.assertEqual(sub[0][4], (15, 5))
        self.assertEqual(sub[0][5], (15, 7))
        self.assertEqual(sub[0][-1], (10, 10))          # z closes
        self.assertEqual(sub[1], [(13, 13), (14, 14)])  # m after z is relative to the start point

    def test_arc_endpoint_reached(self):
        sub = S.flatten_path("M0 0 a10 10 0 0 1 20 0")[0]
        self.assertEqual(len(sub), 1 + S.SEGMENTS)
        self.assertTrue(close(sub[-1], (20, 0)))
        # a half circle of radius 10 centred at (10, 0): every point is 10 from it
        for p in sub:
            self.assertAlmostEqual(math.hypot(p[0] - 10, p[1]), 10, places=6)
        # compressed flags and a scaled-up radius
        sub = S.flatten_path("M0 0 A1 1 0 01 20 0")[0]
        self.assertTrue(close(sub[-1], (20, 0)))
        sub = S.flatten_path("M5 5 a7 7 0 1 0 -3 8")[0]
        self.assertTrue(close(sub[-1], (2, 13)))

    def test_cubic_and_smooth_cubic(self):
        sub = S.flatten_path("M0 0 C0 10 10 10 10 0 S20 -10 20 0")[0]
        self.assertEqual(len(sub), 1 + 2 * S.SEGMENTS)
        self.assertTrue(close(sub[S.SEGMENTS], (10, 0)))
        self.assertTrue(close(sub[-1], (20, 0)))
        # S reflects the previous second control point (10,10) about (10,0) -> (10,-10)
        t = 0.5
        p0, p1, p2, p3 = (10, 0), (10, -10), (20, -10), (20, 0)
        mid = tuple((1-t)**3*a + 3*(1-t)**2*t*b + 3*(1-t)*t*t*c + t**3*d
                    for a, b, c, d in zip(p0, p1, p2, p3))
        self.assertTrue(close(sub[S.SEGMENTS + S.SEGMENTS // 2], mid))
        # relative c and s
        sub = S.flatten_path("m0 0 c0 10 10 10 10 0 s10 -10 10 0")[0]
        self.assertTrue(close(sub[-1], (20, 0)))
        # quadratic, absolute and relative, and T reflection
        sub = S.flatten_path("M0 0 Q5 10 10 0 q5 -10 10 0 T30 0")[0]
        self.assertTrue(close(sub[-1], (30, 0)))

    def test_longest_subpath_kept(self):
        d = "M0 0 l1 0 M0 0 l50 0 l0 50 M0 0 l3 0"
        subs = S.flatten_path(d)
        self.assertEqual(len(subs), 3)
        self.assertEqual(S.longest_subpath(subs), [(0, 0), (50, 0), (50, 50)])

    def test_rdp_caps_points(self):
        pts = [(i * 0.1, math.sin(i * 0.1) * 20) for i in range(2000)]
        out = S.simplify(pts, eps=0.5, max_points=200)
        self.assertLessEqual(len(out), 200)
        self.assertEqual(out[0], pts[0])
        self.assertEqual(out[-1], pts[-1])
        # a straight line collapses to its ends
        self.assertEqual(S.simplify([(0, 0), (1, 0), (2, 0), (3, 0)], 0.5, 200), [(0, 0), (3, 0)])
        # a tiny epsilon on a wiggly line would exceed the cap, so epsilon is raised
        noisy = [(i, (i * 7919) % 13) for i in range(1000)]
        self.assertLessEqual(len(S.simplify(noisy, 0.01, 200)), 200)

    def test_normalised_into_unit_box(self):
        out = S.normalise([(100, 300), (300, 300), (300, 200), (100, 300)])
        xs = [p[0] for p in out]
        ys = [p[1] for p in out]
        self.assertEqual(min(xs), 0)
        self.assertEqual(min(ys), 0)
        self.assertEqual(max(xs), 1)       # larger side spans 0-1
        self.assertEqual(max(ys), 0.5)     # y keeps its direction, scaled by the same factor
        self.assertEqual(out[0], [0.0, 0.5])
        self.assertNotEqual(out[-1], out[0])   # closing point equal to the first is dropped
        self.assertEqual(len(out), 3)
        self.assertEqual(S.normalise([(0, 0), (1 / 3, 2 / 3), (1, 1)])[1], [0.333, 0.667])


class SvgTests(unittest.TestCase):
    def setUp(self):  # fail() prints to stderr; keep the test output clean
        saved, sys.stderr = sys.stderr, io.StringIO()
        self.addCleanup(setattr, sys, "stderr", saved)

    def _svg(self, style, extra=""):
        return ('<svg xmlns="http://www.w3.org/2000/svg">'
                '<path style="fill:none;stroke:#fff;stroke-width:5" d="M0 0 L1 1"/>'
                f'<path style="{style}"{extra} d="M0 0 L100 0 L100 50"/></svg>')

    def test_style_without_spaces_selected(self):
        # madring-1.svg writes "stroke:#000" with no spaces
        d, tr = S.outline_path_data(self._svg("fill:none;stroke:#000;stroke-width:20"), "madring-1")
        self.assertEqual(d, "M0 0 L100 0 L100 50")
        d, _ = S.outline_path_data(self._svg("fill: none; stroke: #000; stroke-width: 20;"), "x")
        self.assertEqual(d, "M0 0 L100 0 L100 50")

    def test_no_black_path_fails_loudly(self):
        with self.assertRaises(SystemExit):
            S.outline_path_data(self._svg("fill:none;stroke:#fff"), "nope")
        with self.assertRaises(SystemExit):   # stroke-opacity etc. must not match "stroke"
            S.outline_path_data(self._svg("fill:#000;stroke-width:20"), "nope")

    def test_translate_ignored_other_transform_stops(self):
        d, _ = S.outline_path_data(self._svg("stroke:#000", ' transform="translate(-10 -20)"'), "a")
        self.assertEqual(d, "M0 0 L100 0 L100 50")
        for bad in ('rotate(5)', 'scale(2)', 'translate(1 2) scale(2)', 'matrix(1 0 0 1 0 0)'):
            with self.assertRaises(SystemExit):
                S.outline_path_data(self._svg("stroke:#000", f' transform="{bad}"'), "a")


class DataTests(unittest.TestCase):
    def test_lap_time_kept_verbatim(self):
        text = '- position: 1\n  driverId: ayrton-senna\n  time: "1:38:28.128"\n  laps: 71\n'
        rows = S.load_yaml(io.StringIO(text))
        self.assertEqual(rows[0]["time"], "1:38:28.128")
        res = S.build_result(rows, [], [], [])
        self.assertEqual(res["winnerTime"], "1:38:28.128")
        self.assertIsInstance(res["winnerTime"], str)
        self.assertEqual(res["winnerLaps"], 71)

    def test_strings_loader_keeps_dates_and_times(self):
        data = S.load_yaml(io.StringIO("date: 1991-03-24\ntime: 17:00\nround: 2\n"))
        self.assertEqual(data["date"], "1991-03-24")
        self.assertEqual(data["time"], "17:00")
        self.assertEqual(data["round"], "2")

    def test_pole_falls_back_to_grid_and_no_winner_no_result(self):
        race = S.load_yaml(io.StringIO("- position: 1\n  driverId: a\n  constructorId: x\n  time: \"1:00:00.000\"\n  laps: 10\n"))
        grid = S.load_yaml(io.StringIO("- position: 1\n  driverId: g\n"))
        self.assertEqual(S.build_result(race, [], grid, [])["pole"], "g")
        self.assertIsNone(S.build_result([], [], grid, []))

    def test_refuses_other_commit(self):
        with tempfile.TemporaryDirectory() as d:
            env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.invalid",
                       GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@example.invalid")
            subprocess.run(["git", "init", "-q", d], check=True, env=env)
            subprocess.run(["git", "-C", d, "commit", "-q", "--allow-empty", "-m", "x"], check=True, env=env)
            proc = subprocess.run([sys.executable, "-I", os.path.join(HERE, "f1db-subset.py"),
                                   "--f1db", d, "--out", os.path.join(d, "out.json")],
                                  capture_output=True, text=True)
            self.assertNotEqual(proc.returncode, 0)
            self.assertIn(S.PINNED_COMMIT, proc.stderr)
            self.assertFalse(os.path.exists(os.path.join(d, "out.json")))

    def test_refuses_dirty_clone(self):
        with tempfile.TemporaryDirectory() as d:
            env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.invalid",
                       GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@example.invalid")
            subprocess.run(["git", "init", "-q", d], check=True, env=env)
            subprocess.run(["git", "-C", d, "commit", "-q", "--allow-empty", "-m", "x"], check=True, env=env)
            S.check_clean(d)  # clean: no exit
            with open(os.path.join(d, "stray.yml"), "w") as f:
                f.write("x: 1\n")
            with self.assertRaises(SystemExit):
                S.check_clean(d)

    def test_race_without_laps_or_constructor_fails(self):
        good = {"season": 1991, "laps": 71, "result": {"podium": [{"driver": "a", "constructor": "x"}]}}
        S.check_entry(good, "1991 good")  # no exit
        with self.assertRaises(SystemExit):
            S.check_entry({"season": 1991}, "1991 no laps")
        with self.assertRaises(SystemExit):
            S.check_entry({"season": 1991, "laps": 71,
                           "result": {"podium": [{"driver": "a", "constructor": None}]}}, "1991 no constructor")


if __name__ == "__main__":
    unittest.main()
