"""Regression cases for display-queue and input timing measurements."""
import unittest
from check_frames import depth_runs, event_delay, poll_depths


class FrameLatency(unittest.TestCase):
    def test_arrival_integration(self):
        rows = [{}, dict(sample_interval_ms=20, sample_to_present_ms=30)]
        for actual, expected in zip(event_delay(rows), (40, 40, 49)):
            self.assertAlmostEqual(actual, expected, places=4)

    def test_long_poll_has_more_event_weight(self):
        # One quarter arrive in [0,10], with a 10 ms render delay.
        # The rest arrive in [10,40], with a 20 ms render delay.
        rows = [{}, dict(sample_interval_ms=10, sample_to_present_ms=10),
                dict(sample_interval_ms=30, sample_to_present_ms=20)]
        for actual, expected in zip(event_delay(rows), (30, 30, 48)):
            self.assertAlmostEqual(actual, expected, places=4)

    def test_present_at_poll_is_already_visible(self):
        rows = [dict(draw_s=i, acquire_ms=0, presented_s=i+2, notified_s=i+3)
                for i in range(5)]
        self.assertEqual(list(poll_depths(rows)), [(2, 1), (3, 1), (4, 1)])

    def test_persistent_change_ignores_short_stalls(self):
        depths = [2]*37+[1]*68
        depths[12:15] = [1]*3
        depths[72:76] = [2]*4
        self.assertEqual(list(depth_runs(list(enumerate(depths, 3)))),
                         [(3, 40, 2), (40, 108, 1)])
        self.assertEqual(list(depth_runs([])), [])


if __name__ == '__main__':
    unittest.main()
