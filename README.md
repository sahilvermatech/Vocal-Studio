# Vocal Studio for Mac

## First recording

1. Unzip Vocal-Studio.zip on an Apple silicon Mac. Quit any older copy of Vocal Studio before opening the new app. Move it to Applications if you want to keep it there.
2. Select KREO KAST in the top right. Click Enable mic and allow microphone access. Look for movement on INPUT as you speak.
3. Try Founder Voice for clear narration, Studio Pro for a balanced voice, or Premium Podcast for warmth. Speak a handspan from the mic, slightly to one side of the air from your mouth. If the input hits red, reduce the physical mic gain.
4. To set up My Signature Voice, go to Mic setup and start calibration. Stay silent for 3 seconds, then read aloud for 15. Your new profile is applied automatically. Use Auto to combine voice measurements with automatic levelling. Use Simple for tone changes or Expert for filters and dynamics.
5. Record, pause as needed, then Stop & save. You can adjust the voice while recording. Use headphones for monitoring. Click Mic off when finished.

## Routing into calls

Enable your Kreo, choose a preset and open Virtual mic. Click Start virtual mic. If macOS asks, allow audio capture for Vocal Studio. The app creates a public Core Audio input called Vocal Studio Mic with a tap on this app’s processed stream. It does not request a global system mix or change the Mac’s default input. Keep the studio running and select Vocal Studio Mic as the microphone in the receiving app.

Click Check signal and speak for eight seconds. It reads the virtual input without making a file. Check the receiving app’s meter as well. Reopen the receiving app if its input list is stale. Grant that app microphone access if required. If macOS requests a relaunch, finish the take first. Other applications with mic access can select the routed input while it is active. Stop routing after your call. Pause only pauses the recording.

If the native route is unavailable, the alternative uses BlackHole 2ch, installed separately from the link in the app. Select Route to BlackHole and choose BlackHole 2ch as the other app’s input. Keep system output on speakers or headphones. The studio sends a mono voice signal. Do not send the call output to BlackHole. Neither route requires enabling monitoring. Live monitoring and virtual routing are mutually exclusive.

## Editing and output

- Recordings → Edit take opens a waveform. Drag over the audio to mark a range. Keep range trims the outside. Cut range removes the inside. Split at start creates adjacent clips. Click a clip to select it. Undo and redo apply to cuts.
- Hear original and Hear studio play the saved files immediately. Matched A and Matched B render with the same loudness target for comparison. For an isolated comparison, leave cleanup and backing tracks off. Choose Current to process the original again with the current Studio controls.
- Add your own backing audio, set its gain and start time, and turn on ducking to lower it while speaking. Backing tracks are linked only for this editing session. Export the mix before changing takes or quitting.
- The pause tool shortens long quiet passages. Preview before export because background noise can affect detection. Keep the original files. Start with WAV 24-bit for editing or MP3 for sharing.
- To transcribe, select a language and click Transcribe. Uses on-device Apple Speech, subject to language availability, authorisation and recognition duration limits. The transcript refers to the full Studio file. Only filler words returned by the recogniser can be flagged.

## Storage and signal processing

Recordings and setup live in Music/Vocal Studio inside your home folder. Both mono WAV files use 48 kHz 32-bit float, together about 1.38 GB per hour. The recorder closes at the WAV size limit of about 6 hours 12 minutes per take. Headers are refreshed every second and incomplete recording folders are checked on launch. Keep backups. Recovery cannot guarantee restoration after a power loss.

Original is the signal supplied by macOS before the studio effects. Hardware settings and system mic modes can affect it. The app does not change the physical mic gain or recover clipped hardware audio. The Studio strip uses filters, an expander, a tail attenuator, de-essing, transient smoothing, compression, levelling, saturation and peak limiting. Depth changes tone, not pitch. Breath, room, pop and click controls reduce likely artefacts and can affect speech. They cannot remove all echo, background voices or room noise. The score and distance advice are estimates based on signal levels, not a measured distance or room impulse response. On-device sound labelling uses Apple Sound Analysis. Voice Isolation is a separate macOS feature available on supported inputs. No speech or recording is sent to an external AI service by this app.

## Build and test

The application targets arm64 macOS 14.4 and later. It uses native Swift, AVFoundation, Core Audio, Sound Analysis, Speech and a local WebKit interface. No server is needed. Editor renders and import use the local FFmpeg executable in /opt/homebrew/bin or /usr/local/bin. No copy of FFmpeg is redistributed. This is a locally ad-hoc signed personal build without Developer ID notarization. The source provides a local build option using Apple's Swift compiler and macOS SDK 26 or later.

Run these commands in the VocalStudio source directory after quitting the app. The build script writes the app and its ZIP to the adjacent outputs directory. Use a separate DESTINATION directory if keeping earlier builds.

```sh
./build.command
swiftc Audio.swift Editor.swift Tests/main.swift -o ../work/audio-test
../work/audio-test
node Tests/ui.cjs
```

The audio test uses generated signals and local temporary files. The UI test uses a simulated browser bridge and mock device. Live audio, Apple speech assets, other applications and privacy prompts require a real Mac for end-to-end verification.
