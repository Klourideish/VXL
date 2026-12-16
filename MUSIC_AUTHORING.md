# Music authoring for VXL

For synchronised character cues see [motion scheduling and offline scores](capabilities/motion@0.1/README.md). Preserve the existing audio transport and rhythm timing. Use [the offline mixer](verification/toolkit/score.py) to pair a recorded cue window with a headless capture. Verify live output separately.

Start with what the player should feel and what the music should leave audible. A racing cue can make speed feel continuous between peaks. A lobby can stay welcoming through many repetitions. Write a short sketch with a pulse, a bass part and one musical idea. Expand once those parts work together at a quiet listening level.

## Rhythm and groove

- Establish the meter and subdivision. In 4/4, where a quarter note is one beat, eighths are 0.5 beats, sixteenths 0.25, and eighth-note triplets 1/3. Decide which part establishes the pulse and which part makes it feel faster or slower. Half-time at 144 BPM can feel like 72 BPM while the hats retain the faster grid.
- Give syncopation a reference point. An offbeat accent can anticipate the next chord, answer a kick, or sustain over a stronger beat. Test a part against a plain pulse and then against the bass. If an offbeat note sounds detached in both combinations, change its length, accent or destination.
- Program a groove in two- or four-bar sentences. Keep the backbeat recognizable, then change one kick, a hat accent or the length of a rest where a phrase answers. Use consistent swing or delay on related subdivisions. Deliberate accent and timing patterns usually establish feel more clearly than independent random jitter.
- Give drums a hierarchy. Use a primary kick and backbeat, quieter subdivisions and occasional ghost notes. A useful fill points to a phrase change and makes room for the following downbeat. Shortening a hat pattern or withholding the last kick can have the same structural effect as a roll.
- Check the bass and percussion alone. One option is to share the first attack, then let the bass answer in the gaps. Another is to leave the kick on a strong beat while the bass anticipates a chord change. Adjust the gates and note releases as well as the onsets, because two parts can compete long after their attacks.

## Harmony, melody and phrasing

- Choose a tonal home and a small starting vocabulary. A major, minor, Dorian or pentatonic palette can all work. A chord supplies stable notes for a melodic arrival. Passing notes, suspensions and chromatic approaches gain meaning from where they resolve. In E minor, D♯ over B7 naturally points to E. In a modal cue, a stable bass pedal and changing upper notes can supply enough motion for a whole section.
- Write the bass roots and the highest chord voice before filling in the middle. Keep common tones and try steps or small intervals in adjacent inner voices. Inversions can connect chords smoothly. A large leap is useful when it marks a new phrase or register. Give the lowest pitched part ownership of the roots and let chords above it use fewer notes.
- Make a motif with a distinct contour **and** a distinct rhythm. Write a two-bar question and a response that shares the opening gesture but changes where it lands. Build longer phrases through repetition with a change of ending, register, harmonization, rhythm or instrument. Keep enough of the original gesture audible that its return is recognizable.
- Listen for breathing room. If the melody ends early, give a short answer to the bass or a pluck, or leave the space open. A counterline is easiest to follow when it answers the lead or moves more slowly. Two busy melodies in the same range can obscure both.

These are general arranging techniques. For interactive examples of bass placement and form, see Ableton. For practical voicing, see Open Music Theory. [Basslines](https://learningmusic.ableton.com/make-basslines/make-basslines.html) · [Song structure](https://learningmusic.ableton.com/song-structure/song-structure.html) · [Jazz voicings](https://human.libretexts.org/Bookshelves/Music/Music_Theory/Open_Music_Theory_2e_%28Gotham_et_al.%29/06%3A_Jazz/6.03%3A_Jazz_Voicings)

## Arrangement and mixing

1. **Give each section a job.** State the motif, answer it, build toward an arrival, give the listener recovery time, or return with something changed. Mark the expected point of arrival on the timeline before adding details.
2. **Build through musical changes.** Reduce or suspend the bass, move to a dominant or an unresolved upper note, increase subdivision for a bar, or shorten the lead phrase. A brief gap can make a drop feel larger than adding another loud layer. Bring the groove back with a clear first attack. Save the brightest or highest statement for a later return if the first drop already makes the idea clear.
3. **Choose instruments by role.** A focused sub carries weight, a brighter bass carries articulation, a short midrange sound can carry the hook, and a softer chord voice can supply width. Set register and note lengths before turning to EQ. Where the kick and sub overlap, try a shorter kick, stagger their hits, or duck the bass briefly. Check whether the higher bass still makes the line readable on speakers that reproduce little sub.
4. **Treat sends as part of the rhythm.** Keep the kick and sub centred and fairly dry when they need to define the beat. Audition delay repeats against the following phrase. Keep the lead’s note attacks clear and use reverb on selected parts for depth. If a tail muddies the next chord or drop, shorten it, reduce the send, or leave a gap.
5. **Set dynamics at phrase scale.** Vary accents within a groove and density between sections. Balance the quiet sections at the intended monitor level. Compare at matched listening level, listen in mono and with gameplay cues if available, and loop at least two complete passes. Listen for a cadence that leads back into the opening as well as for a clean sample seam.

### Tempo-synchronised modulation

The conversion from cycles per quarter note to Hz is `BPM / 60 × cycles per beat`. At 144 BPM, one, two, three and four cycles per beat are 2.4, 4.8, 7.2 and 9.6 Hz. A straight eighth-note wobble is two cycles per beat, an eighth-note-triplet wobble is three, and a dotted eighth takes 0.75 beats per cycle.

In SoundLab, the score’s fifth note value sets the LFO rate in Hz. Zero uses the preset’s rate. The phase restarts per note, so a sustained gate lets the listener hear the pattern, and a deliberate retrigger can put the filter opening on a musical accent. Use a small vocabulary of rates and reserve a faster subdivision for an answer or a fill. Keep a stable low fundamental if the modulated layer has strong level changes. [Tempo-locked filter wobble](https://www.musicradar.com/tuition/tech/how-to-make-a-dubstep-wobble-bass-sound-in-garageband-497980)

## Style starting points

These are options to audition, with room for mixed influences and exceptions.

| Style | Groove and bass | Harmony, lead and form |
| --- | --- | --- |
| Melodic dubstep and breakbeat | Half-time snare with syncopated kicks, or a faster broken beat. Keep some room between strong low-end attacks. Use small subdivisions to imply speed. | Give the hook a clear space above the sub and mid-bass. Bring back the hook at drops or let the bass answer it. Use a restrained section to set up the return. |
| House, synthwave and other electronic cues | Try four-on-the-floor or an insistent eighth-note bass pulse. Let hats, chord stabs and bass gates establish the offbeats. | A short progression and repeated motif can carry a long section if voicing, density and filter openings change at perceptible phrase boundaries. |
| Lounge, downtempo and bossa-influenced | Use a light drum texture with a reliable bass pulse. For a bossa-influenced feel, try straight subdivisions and syncopated chord strokes. For a swung lounge cue, coordinate subdivisions among drums, bass and lead. | Try warm keys, nylon plucks or mallets. Let extensions colour a clear bass line. Short melodic answers and gentle turnarounds suit long sessions. |
| Jazz-inspired | Establish the feel first. A walking line can outline chord changes with steps and approach notes. A modal groove can sit on a simple repeated figure. | Try thirds and sevenths moving by step across a ii–V–I, or sustain a mode and use call-and-response. Leave space between comping and melodic statements. |
| Ambient | Use slow envelopes, offset entries, recurring textures or a light pulse. Let some sounds decay fully before the next entrance. | Limit harmonic density and vary register or colour slowly. Build a feeling of motion with changes in overlap. For a fixed game loop, choose a return that works with the actual composite tails. |
| Game music | Set density for the scene. A racing cue can carry a definite pulse while a lobby cue leaves more room for interaction sounds. | Give recurring scenes a short identity that can recur in different arrangements. Plan the loop from the start. Try the join during gameplay and check that cues, dialogue and UI remain intelligible. |

## Composition repairs

| If you hear… | Try… |
| --- | --- |
| An endlessly repeating percussion loop | Keep the signature backbeat. Write an answering bar, a phrase-ending fill or a momentary dropout, and scale the hat pattern to the section. |
| An arbitrary sound effect interrupting the music | Remove it and listen again. If the transition needs a cue, derive it from the existing kit, chord, lead or silence and place it relative to the phrase boundary. |
| Disconnected offbeat notes | Tap the pulse. Recast the notes as an anticipation, answer or sustained accent. Simplify the part until its relationship to the pulse is audible. |
| Excessive instrumentation | Mute a part and name what is lost. If its role is already covered, leave it out, change the register, or alternate it with the part it competes with. |
| Random variation without purpose | Pick the feature the listener should recognize, then vary one related feature to mark an answer, a build, a return or a change of scene. |
| A technically clean loop that feels like a restart | Give the last bar a musical pickup or resolution into the first. Compare percussion density, bass register, chord direction and tail levels on both sides. |

Finish by playing the cue in its intended context. Ask what can be hummed after one pass, whether the groove survives a quiet playback level, and whether the musical return still feels natural after repeated loops.
