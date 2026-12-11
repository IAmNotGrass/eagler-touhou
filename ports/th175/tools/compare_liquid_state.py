#!/usr/bin/env python3
"""Find the first differing fields in two Windows liquid diagnostic captures."""
import argparse
import collections
import itertools
import json
import struct
from pathlib import Path


HEADER = struct.Struct('<15I')
PARTICLE = struct.Struct('<18I')
FIELDS = (
    'requested', 'processed', 'queue_read', 'queue_write', 'dynamic_count', 'static_count',
    'coefficient_1a788', 'coefficient_1a78c', 'coefficient_1a790', 'coefficient_1a794',
    'paused', 'lock_depth',
)
PARTICLE_FIELDS = (
    'flags_04', 'x', 'y', 'previous_x', 'previous_y', 'field_18', 'field_1c', 'vx', 'vy',
    'field_28', 'field_2c', 'field_30', 'field_34', 'field_38', 'field_3c', 'field_40',
    'type', 'flags_48',
)
STATUSES = ('stable', 'busy', 'changed', 'invalid_list')


def samples(path):
    with path.open('rb') as source:
        if source.read(8) != b'THLIQ001':
            raise ValueError(f'{path}: invalid liquid snapshot signature')
        previous = None
        while block := source.read(HEADER.size):
            if len(block) != HEADER.size:
                raise ValueError(f'{path}: incomplete frame header')
            frame, status, count, *state = HEADER.unpack(block)
            if (status >= len(STATUSES) or count > 1024 or (status and count)
                    or (previous is not None and frame <= previous)):
                raise ValueError(f'{path}: invalid sample at frame {frame}')
            body = source.read(count * PARTICLE.size)
            if len(body) != count * PARTICLE.size:
                raise ValueError(f'{path}: incomplete particle data at frame {frame}')
            yield frame, status, state, count, body
            previous = frame
        if previous is None:
            raise ValueError(f'{path}: no frame samples')


def compare(a, b):
    first_counter = first_particle = None
    low = high = None
    frames = joint_stable = 0
    statuses = [collections.Counter(), collections.Counter()]
    first_particle_frames = [None, None]
    extra = None
    for left, right in itertools.zip_longest(a, b):
        if left is None or right is None:
            # One run went on longer (a host runs to the last frame number + 1):
            # compare the frames both cover and report the rest.
            side, sample = ('b', right) if left is None else ('a', left)
            if extra is None:
                extra = {'capture': side, 'from': sample[0], 'frames': 0}
            extra['frames'] += 1
            continue
        if left[0] != right[0]:
            raise ValueError(f'captures cover different frames ({left[0]} vs {right[0]})')
        frame, status_a, state_a, count_a, particles_a = left
        _, status_b, state_b, count_b, particles_b = right
        if low is None:
            low = frame
        high = frame
        frames += 1
        for index, (status, count) in enumerate(((status_a, count_a), (status_b, count_b))):
            statuses[index][STATUSES[status]] += 1
            if count and first_particle_frames[index] is None:
                first_particle_frames[index] = frame
        # Lock ownership can change simply because of when the observer ran.
        values = {k: [x, y] for k, x, y in zip(FIELDS[:-1], state_a, state_b) if x != y}
        if values and first_counter is None:
            first_counter = {'frame': frame, 'fields': values, 'sample_status': [STATUSES[status_a], STATUSES[status_b]]}
        if status_a or status_b:
            continue
        joint_stable += 1
        if particles_a == particles_b or first_particle is not None:
            continue
        first_particle = {'frame': frame, 'counts': [count_a, count_b],
                          'compared_state': {k: [x, y] for k, x, y in zip(FIELDS, state_a, state_b)}}
        pairs = zip(PARTICLE.iter_unpack(particles_a), PARTICLE.iter_unpack(particles_b))
        for index, (particle_a, particle_b) in enumerate(pairs):
            if particle_a != particle_b:
                first_particle.update(particle_index=index, differing_fields={
                    key: [f'{x:08x}', f'{y:08x}']
                    for key, x, y in zip(PARTICLE_FIELDS, particle_a, particle_b) if x != y
                })
                break
    return {'range': [low, high], 'frames': frames, 'only_in_one_capture': extra, 'joint_stable': joint_stable,
            'statuses': [dict(counts) for counts in statuses],
            'first_particle_frames': first_particle_frames,
            'first_counter_difference': first_counter, 'first_stable_particle_difference': first_particle}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('a', type=Path)
    parser.add_argument('b', type=Path)
    args = parser.parse_args()
    try:
        print(json.dumps(compare(samples(args.a), samples(args.b)), indent=2))
    except (OSError, ValueError) as exc:
        parser.exit(1, f'{exc}\n')


if __name__ == '__main__':
    main()
