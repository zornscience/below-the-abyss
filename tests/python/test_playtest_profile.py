"""Rules of tools/build_playtest_profile.py that need no Godot run. Synthetic saves only."""
import copy
import importlib.util
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools'))
spec = importlib.util.spec_from_file_location('build_playtest_profile', ROOT / 'tools/build_playtest_profile.py')
p = importlib.util.module_from_spec(spec)
spec.loader.exec_module(p)


def dock_save(bloom='zone1-light-bloom-collect', sentinel='zone2-sentinel-release'):
    return {
        'format': 'bta-expedition', 'schema_version': 10, 'region_id': 'continental_shelf',
        'journey': {'commissioned': True, 'phase': 'refit'},
        'story': {'decisions': [bloom, sentinel], 'flags': [], 'resonance': 0},
        'prototype': {'ammunition': 10, 'campaign': {'awards': ['commission', 'twilight-expedition'],
                                                     'ranks': {'hull': 0, 'sonar': 1, 'engine': 0}}},
        'progress': {'research': ['twilight-net-survey', 'sunlit-silver-shoal']},
        'player': {}, 'route': {}, 'terrain': [], 'legacy_conclusion': False, 'legacy_imported': True,
    }


class ProfileTests(unittest.TestCase):
    def test_a_dock_checkpoint_with_the_requested_choices_is_accepted(self):
        self.assertEqual(len(dock_save()), p.SCHEMA_FIELDS)
        p.validate_profile(dock_save(), 'collect', 'release')
        p.validate_profile(dock_save('zone1-light-bloom-observe', 'zone2-sentinel-capture'), 'observe', 'capture')

    def test_a_checkpoint_left_at_the_twilight_tether_is_rejected(self):
        save = dock_save()
        save['journey']['phase'] = 'twilight'
        with self.assertRaisesRegex(ValueError, 'not at the Halcyon dock'):
            p.validate_profile(save, 'collect', 'release')

    def test_choices_other_than_the_requested_ones_are_rejected(self):
        with self.assertRaisesRegex(ValueError, 'zone2-sentinel-capture'):
            p.validate_profile(dock_save(), 'collect', 'capture')
        with self.assertRaisesRegex(ValueError, 'zone1-light-bloom-observe'):
            p.validate_profile(dock_save(), 'observe', 'release')

    def test_an_unclaimed_debrief_is_rejected(self):
        save = dock_save()
        save['prototype']['campaign']['awards'] = ['commission']
        with self.assertRaisesRegex(ValueError, 'debrief'):
            p.validate_profile(save, 'collect', 'release')

    def test_another_schema_version_or_field_count_is_rejected(self):
        save = dock_save()
        save['schema_version'] = 11
        with self.assertRaisesRegex(ValueError, 'schema'):
            p.validate_profile(save, 'collect', 'release')
        save = dock_save()
        save['extra'] = 1
        with self.assertRaisesRegex(ValueError, 'schema'):
            p.validate_profile(save, 'collect', 'release')

    def test_the_lost_sentinel_outcome_is_not_offered(self):
        self.assertNotIn('lost', p.SENTINEL)

    def test_the_manifest_reports_ranks_and_sorted_research_and_says_it_is_scripted(self):
        details = p.manifest(dock_save(), 'collect', 'release', 'abc123')
        self.assertEqual(details['ranks']['hull'], 0)
        self.assertEqual(details['research'], ['sunlit-silver-shoal', 'twilight-net-survey'])
        self.assertIn('not human play', details['built_by'])
        self.assertEqual(details['source_commit'], 'abc123')

    def test_the_settings_and_evidence_variables_are_isolated(self):
        env = p.xdg(Path('/x'))
        self.assertEqual(env['XDG_DATA_HOME'], '/x/data')
        self.assertNotIn('BTA_EVIDENCE_DIR', env)

    def test_a_non_empty_output_folder_is_never_overwritten(self):
        with tempfile.TemporaryDirectory() as folder:
            (Path(folder) / 'keep.txt').write_text('participant data')
            with self.assertRaisesRegex(RuntimeError, 'not empty'):
                p.build('collect', 'release', Path(folder))
            self.assertEqual((Path(folder) / 'keep.txt').read_text(), 'participant data')


if __name__ == '__main__':
    unittest.main()


def gardens_save(crystal='zone3-crystal-leave', drill='zone4-drill-sabotage', warden='zone5-warden-answer', resonance=40):
    save = dock_save()
    save['story']['decisions'] += [d for d in (crystal, drill, warden) if d]
    save['story']['resonance'] = resonance
    save['progress']['research'] += ['caves-mara-log-one', 'vents-drone-data-core', 'plain-mara-final-log']
    return save


DEEP = {'crystal': 'leave', 'drill': 'sabotage', 'warden': 'answer'}


class GardensProfileTests(unittest.TestCase):
    """LG-6: the gardens-ready target."""

    def test_a_gardens_dock_checkpoint_with_the_requested_choices_is_accepted(self):
        p.validate_profile(gardens_save(), 'collect', 'release', DEEP)
        p.validate_profile(gardens_save(crystal=None), 'collect', 'release', dict(DEEP, crystal='none'))

    def test_a_missing_zone_choice_is_rejected(self):
        with self.assertRaisesRegex(ValueError, 'zone5-warden-drive-off'):
            p.validate_profile(gardens_save(), 'collect', 'release', dict(DEEP, warden='drive-off'))
        with self.assertRaisesRegex(ValueError, 'zone4-drill-defend'):
            p.validate_profile(gardens_save(), 'collect', 'release', dict(DEEP, drill='defend'))

    def test_a_missing_required_record_is_rejected(self):
        save = gardens_save()
        save['progress']['research'].remove('plain-mara-final-log')
        with self.assertRaisesRegex(ValueError, 'plain-mara-final-log'):
            p.validate_profile(save, 'collect', 'release', DEEP)

    def test_an_unrequested_crystal_decision_is_rejected(self):
        with self.assertRaisesRegex(ValueError, 'no crystal decision'):
            p.validate_profile(gardens_save(), 'collect', 'release', dict(DEEP, crystal='none'))

    def test_tiers_match_the_story_bible(self):
        self.assertEqual(p.tier(40), 'listener')
        self.assertEqual(p.tier(39), 'neutral')
        self.assertEqual(p.tier(-39), 'neutral')
        self.assertEqual(p.tier(-40), 'hostile')

    def test_the_manifest_says_how_zones_3_to_5_were_reached(self):
        details = p.manifest(gardens_save(resonance=-40), 'collect', 'release', 'abc', dict(DEEP, drill='defend', warden='drive-off'))
        self.assertEqual(details['tier'], 'hostile')
        self.assertIn('not simulated controller input', details['zones_3_to_5'])
        self.assertNotIn('tier', p.manifest(dock_save(), 'collect', 'release', 'abc'))

    def test_the_default_output_names_the_choices(self):
        self.assertTrue(str(p.default_out('collect', 'release', DEEP)).endswith('collect-release-leave-sabotage-answer'))
        self.assertTrue(str(p.default_out('collect', 'release')).endswith('collect-release'))

    def test_each_tier_preset_lands_in_its_tier_by_the_real_choice_deltas(self):
        """The presets are checked against resources/story/*.tres, the data the game uses."""
        import re
        deltas = {}
        for path in (ROOT / 'resources/story').glob('*.tres'):
            text = path.read_text(encoding='utf-8')
            found = re.search(r'stable_id = &"([^"]+)"', text)
            delta = re.search(r'resonance_delta = (-?\d+)', text)
            if found:
                deltas[found.group(1)] = int(delta.group(1)) if delta else 0
        for name, preset in p.TIER_PRESETS.items():
            chosen = [p.BLOOM['collect'], p.SENTINEL['release'], *p.deep_decisions(preset)]
            resonance = sum(deltas[d] for d in chosen)
            self.assertEqual(p.tier(resonance), name, f"{name} preset lands at {resonance}")

    def test_every_reachable_tier_is_built_and_every_unreachable_one_refused(self):
        """Codex on #92: a non-default bloom moved the fixed presets by 30 and built the wrong tier. Reachability is
        brute-forced here from the real deltas, not assumed: Zones 3 to 5 move Resonance by at most 55."""
        import itertools
        deltas = p.choice_deltas()
        for bloom in p.BLOOM:
            for sentinel in p.SENTINEL:
                for wanted in p.TIER_PRESETS:
                    reachable = any(p.tier(p.predict(bloom, sentinel, {'crystal': c, 'drill': d, 'warden': w}, deltas)) == wanted
                                    for c, d, w in itertools.product(p.CRYSTAL, p.DRILL, p.WARDEN))
                    if reachable:
                        deep = p.choose_deep(bloom, sentinel, wanted, deltas=deltas)
                        self.assertEqual(p.tier(p.predict(bloom, sentinel, deep, deltas)), wanted, f"{bloom}/{sentinel}/{wanted}")
                    else:
                        with self.assertRaisesRegex(ValueError, f'reach the {wanted} tier'):
                            p.choose_deep(bloom, sentinel, wanted, deltas=deltas)

    def test_known_reachability_from_zone_one_and_two(self):
        with self.assertRaisesRegex(ValueError, 'hostile'):
            p.choose_deep('observe', 'release', 'hostile')     # starts at +30: the best Zones 3 to 5 can do is -25
        with self.assertRaisesRegex(ValueError, 'listener'):
            p.choose_deep('collect', 'capture', 'listener')    # starts at -30: the best Zones 3 to 5 can do is +25

    def test_the_preferred_preset_is_kept_when_it_lands_and_replaced_when_it_does_not(self):
        self.assertEqual(p.choose_deep('collect', 'release', 'hostile'), p.TIER_PRESETS['hostile'])
        deep = p.choose_deep('observe', 'release', 'neutral')
        self.assertNotEqual(deep, p.TIER_PRESETS['neutral'], "observe is +15, so the default neutral preset reaches +55")
        self.assertEqual(p.tier(p.predict('observe', 'release', deep)), 'neutral')

    def test_explicit_choices_are_kept_and_impossible_requests_are_refused(self):
        self.assertEqual(p.choose_deep('collect', 'release', 'hostile', {'drill': 'defend'})['drill'], 'defend')
        with self.assertRaisesRegex(ValueError, "no Zone 3 to 5 choices reach the hostile tier"):
            p.choose_deep('collect', 'release', 'hostile', {'drill': 'sabotage', 'warden': 'answer'})

    def test_a_built_save_outside_the_requested_tier_is_rejected(self):
        save = gardens_save(drill='zone4-drill-defend', warden='zone5-warden-drive-off', resonance=-25)
        with self.assertRaisesRegex(ValueError, 'hostile tier was requested'):
            p.validate_profile(save, 'collect', 'release', dict(DEEP, drill='defend', warden='drive-off'), 'hostile')
        p.validate_profile(gardens_save(resonance=55), 'collect', 'release', DEEP, 'listener')



def trench_save(hull='zone6-hull-graft', warden='zone5-warden-answer', resonance=70):
    save = gardens_save(warden=warden, resonance=resonance)
    save['story']['decisions'].append(hull)
    save['progress']['research'].append('gardens-mara-air-pocket')
    return save


TRENCH = dict(DEEP, hull='graft')


class TrenchProfileTests(unittest.TestCase):
    """HT-6: the trench-ready target and brief decision C."""

    def test_hull_ids_match_the_game(self):
        deltas = p.choice_deltas()
        for decision in p.HULL.values():
            self.assertIn(decision, deltas)

    def test_the_stand_rule_is_decision_c(self):
        self.assertEqual(p.stand('answer', 'listener'), 'allied')
        self.assertEqual(p.stand('answer', 'neutral'), 'aside')
        self.assertEqual(p.stand('answer', 'hostile'), 'hunted')
        self.assertEqual(p.stand('drive-off', 'listener'), 'hunted')
        self.assertEqual(p.stand('drive-off', 'neutral'), 'hunted')

    def test_hulls_follow_the_gardens_tier_rule(self):
        self.assertTrue(p.hull_allowed('graft', 'neutral'))
        self.assertTrue(p.hull_allowed('tethys', 'listener'))
        self.assertFalse(p.hull_allowed('graft', 'hostile'))
        self.assertFalse(p.hull_allowed('forced', 'neutral'))
        self.assertTrue(p.hull_allowed('forced', 'hostile'))
        self.assertEqual(p.default_hull('hostile'), 'forced')
        self.assertEqual(p.default_hull('listener'), 'graft')

    def test_every_stand_is_reachable_from_every_zone_one_and_two_history_by_the_real_deltas(self):
        deltas = p.choice_deltas()
        for bloom in p.BLOOM:
            for sentinel in p.SENTINEL:
                for wanted in p.STANDS:
                    deep = p.choose_trench(bloom, sentinel, wanted, deltas=deltas)
                    gardens = {key: deep[key] for key in ('crystal', 'drill', 'warden')}
                    self.assertTrue(p.hull_allowed(deep['hull'], p.tier(p.predict(bloom, sentinel, gardens, deltas))))
                    self.assertEqual(p.trench_stand(bloom, sentinel, deep, deltas), wanted, (bloom, sentinel, deep))

    def test_explicit_choices_are_kept_and_impossible_stands_refused(self):
        self.assertEqual(p.choose_trench('collect', 'release', 'aside', {'hull': 'tethys'})['hull'], 'tethys')
        with self.assertRaisesRegex(ValueError, 'no Zone 3 to 6 choices give the allied stand'):
            p.choose_trench('collect', 'release', 'allied', {'warden': 'drive-off'})

    def test_a_trench_dock_checkpoint_is_accepted_and_a_missing_air_pocket_or_hull_rejected(self):
        p.validate_profile(trench_save(), 'collect', 'release', TRENCH, None, 'allied')
        save = trench_save()
        save['progress']['research'].remove('gardens-mara-air-pocket')
        with self.assertRaisesRegex(ValueError, 'gardens-mara-air-pocket'):
            p.validate_profile(save, 'collect', 'release', TRENCH)
        with self.assertRaisesRegex(ValueError, 'zone6-hull-tethys'):
            p.validate_profile(trench_save(), 'collect', 'release', dict(TRENCH, hull='tethys'))

    def test_a_built_save_with_another_stand_is_rejected(self):
        with self.assertRaisesRegex(ValueError, 'allied stand was requested'):
            p.validate_profile(trench_save(resonance=10), 'collect', 'release', TRENCH, None, 'allied')

    def test_the_manifest_reports_the_hull_and_the_stand_and_the_output_names_the_hull(self):
        details = p.manifest(trench_save(), 'collect', 'release', 'abc', TRENCH)
        self.assertEqual(details['target'], 'trench')
        self.assertEqual(details['hull'], 'graft')
        self.assertEqual(details['stand'], 'allied')
        self.assertIn('not played', details['zone_6'])
        self.assertTrue(str(p.default_out('collect', 'release', TRENCH)).endswith('-graft'))
        self.assertEqual(p.manifest(gardens_save(), 'collect', 'release', 'abc', DEEP)['target'], 'gardens')
