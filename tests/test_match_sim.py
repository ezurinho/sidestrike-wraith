"""Physics checks for tools/match_sim.py against the Tuning.lua values.

Car gravity is 9.81 m/s^2 (Tuning.World.gravity, car body gravityScale 1) and
only the ball uses the 0.9 gravity scale. sidestrike.luau jumpTimeForHeight
uses the same 9.81 for the car. Run: python tests/test_match_sim.py
"""

import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))

import match_sim

CAR_G = 9.81
BALL_G = 9.81 * 0.9


class MatchSimGravityTest(unittest.TestCase):
    def test_jump_time_high_branch_uses_car_gravity(self):
        # Same formula as jumpTimeForHeight in sidestrike.luau with gscale 1.
        t1 = 0.233
        a1 = 24.0 + 21.5 - CAR_G
        y1 = 0.9 + 4.0 * t1 + 0.5 * a1 * t1 * t1
        v1 = 4.0 + a1 * t1
        y = 8.0
        a2 = 21.5 - CAR_G
        want = t1 + (-v1 + math.sqrt(v1 * v1 + 2.0 * a2 * (y - y1))) / a2
        self.assertAlmostEqual(match_sim.jump_time_for_height(y), want, places=9)

    def test_jump_time_low_branch_uses_car_gravity(self):
        y = 2.2
        a1 = 24.0 + 21.5 - CAR_G
        want = (-4.0 + math.sqrt(16.0 + 2.0 * a1 * (y - 0.9))) / a1
        self.assertAlmostEqual(match_sim.jump_time_for_height(y), want, places=9)

    def test_airborne_car_falls_at_car_gravity(self):
        car = match_sim.Car(0.0, 10.0, 1)
        car.grounded = False
        car.vy = 0.0
        match_sim.step_car(car, 0.0, 0.0, False, False, False, 0.0, 0.1)
        self.assertAlmostEqual(car.vy, -CAR_G * 0.1, places=6)

    def test_held_jump_rises_with_car_gravity(self):
        car = match_sim.Car(0.0, match_sim.CAR_Y, 1)
        match_sim.step_car(car, 0.0, 0.0, True, True, False, 0.0, 0.1)
        self.assertAlmostEqual(car.vy, 4.0 + (24.0 - CAR_G) * 0.1, places=6)
        self.assertFalse(car.grounded)

    def test_ball_keeps_ball_gravity(self):
        ball = (0.0, 10.0, 0.0, 0.0)
        _, _, _, bvy = match_sim.step_ball(ball, 0.1)
        self.assertAlmostEqual(bvy, -BALL_G * 0.1, places=6)


if __name__ == "__main__":
    unittest.main()
