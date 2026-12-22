"""Regression cases for display-queue and input timing measurements."""
import unittest
from check_frames import slow_spans, depth_runs, event_delay, poll_depths, queue_transitions, shot_response, shot_polling, street_views, visibility_counts


class FrameLatency(unittest.TestCase):
    def test_slow_spans(self):
        def spans(*gaps):
            return list(slow_spans([dict(frame=str(i), interval_ms=str(gap))
                                    for i, gap in enumerate(gaps, 80)]))

        self.assertEqual(spans(38, 19, 25), [])
        self.assertEqual(spans(0, 38, 38, 25, 26, 19, 38, 57),
                         [(81, 82, 76), (84, 84, 26), (86, 87, 95)])
        self.assertEqual(spans(38, 38), [(81, 81, 38)])

    def test_visibility_at_submission(self):
        rows = [dict(window_visible=v, presented_s=t, callback=c, frame=i)
                for i, (v, t, c) in enumerate([("false", 1, "true"), ("true", 0, "true"),
                                              ("false", 0, "true"), ("false", 0, "false")])]
        self.assertEqual(visibility_counts(rows), {("false", "presented"): 1, ("true", "skipped"): 1,
                                                  ("false", "skipped"): 1, ("false", "pending"): 1})
        rows[0]["window_visible"] = ""
        with self.assertRaises(ValueError):
            visibility_counts(rows)

    def test_street_views(self):
        def frame(i, x=-.01, yaw=0, gap=19, visible=False):
            return dict(camera_east_m=x, camera_south_m=-20, camera_height_m=5,
                        camera_pitch_rad=0, camera_yaw_rad=yaw, street="HIGH STREET",
                        interval_ms=gap, frame=i, map_visible=str(visible).lower())

        rows = [frame(0), frame(1), frame(2, 0, -1.57, 38), frame(3, 19, 4.71, 38),
                frame(4, visible=True), frame(5, gap=38), frame(6, gap=38)]
        groups = street_views(rows)
        self.assertEqual([(key, [r["frame"] for r in frames]) for key, frames in groups],
                         [(("HIGH STREET", 0, -1, 2), [2, 3]),
                          (("HIGH STREET", -1, -1, 0), [1, 6])])
        self.assertEqual(street_views([{"frame": 0}]), [])
        with self.assertRaises(ValueError):
            street_views([frame(0, float("nan"))])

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

    def test_queue_change_excludes_outliers_and_splits_elapsed_time(self):
        rows = [dict(sample_to_present_ms=36 if i<40 else 55,
                     presented_s=i, gpu_end_s=i-(.024 if i<40 else .044),
                     interval_ms=38 if i==38 else 19) for i in range(80)]
        rows[38]["sample_to_present_ms"]=100
        runs = [(0,40,1),(40,80,2)]
        pivot, old, new, peak, changes = next(queue_transitions(rows,runs))
        self.assertEqual((pivot,old,new,peak),(40,1,2,38))
        for delta, expected in zip(changes,(19,-1,20)):
            self.assertAlmostEqual(delta,expected)
        self.assertFalse(list(queue_transitions(rows,[(0,40,1),(40,72,2)])))

    def test_shot_response_includes_final_shot_and_ignores_missing_images(self):
        hit = dict(sample_to_present_ms=36, presented_s=1, gpu_end_s=.978)
        final = dict(sample_to_present_ms=55, presented_s=2, gpu_end_s=1.959)
        missing = dict(sample_to_present_ms=0, presented_s=0, gpu_end_s=1.1)
        median, worst, render, wait = shot_response([hit, missing, final])
        self.assertEqual(median, 45.5)
        self.assertIs(worst, final)
        self.assertAlmostEqual(render, 14)
        self.assertAlmostEqual(wait, 41)
        self.assertIsNone(shot_response([missing]))

    def test_shot_polling_groups_only_delivered_frames(self):
        rows = [dict(presented_s=i, poll_wait_ms=wait, interval_ms=gap, sample_to_present_ms=cost)
                for i, (wait, gap, cost) in enumerate([(0, 0, 0), (0, 25, 36), (2, 38, 52), (1, 19, 32)])]
        self.assertEqual(list(shot_polling(rows)), [
            ('all', 3, 1, 40), ('immediate', 1, 0, 36), ('deferred', 2, 1, 42)])
        self.assertEqual(list(shot_polling(rows[:1])), [])

    def test_persistent_change_ignores_short_stalls(self):
        depths = [2]*37+[1]*68
        depths[12:15] = [1]*3
        depths[72:76] = [2]*4
        self.assertEqual(list(depth_runs(list(enumerate(depths, 3)))),
                         [(3, 40, 2), (40, 108, 1)])
        self.assertEqual(list(depth_runs([])), [])


if __name__ == '__main__':
    unittest.main()
