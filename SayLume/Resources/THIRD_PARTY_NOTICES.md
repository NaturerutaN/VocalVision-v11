# Third-Party and Media Notices

## Mouth Animations

VocalVision uses 48 bundled sprite-sheet animations stored in
`SayLume/Resources/Assets.xcassets`:

- 24 front-view sequences named `MouthFront-*`
- 24 side-view sequences named `MouthSide-*`

The side-view sprites are original assets generated for SayLume by
`work/generate_mouth_sprites.py`. The front-view sprites use the MIT-licensed
mouth drawings from Rhubarb Lip Sync, recolored and composed into local sprite
sheets for SayLume. They contain no YouTube, icSpeech, or SpeechSTAR frames.
The app no longer streams mouth video from those services.

## Rhubarb Lip Sync

Source: https://github.com/DanielSWolf/rhubarb-lip-sync

Copyright (c) 2015-2016 Daniel Wolf

Permission is hereby granted, free of charge, to any person obtaining a copy of
this software and associated documentation files (the "Software"), to deal in
the Software without restriction, including without limitation the rights to
use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of
the Software, and to permit persons to whom the Software is furnished to do so,
subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## Speech Synthesis

For lessons without a bundled recording, model speech uses Apple's on-device `AVSpeechSynthesizer`. Availability and voice
quality depend on the voices installed on the user's iPhone.

## No Pronunciation-Accuracy Scoring

VocalVision does not use a third-party speech-recognition or pronunciation-score
SDK. Guidance compares timing, voicing, pitch and spectral features locally.


## Reference audio

Free Spoken Digit Dataset (FSDD) — Jakobovski and contributors
Source: https://github.com/Jakobovski/free-spoken-digit-dataset
Dataset license: Creative Commons Attribution-ShareAlike 4.0 International
https://creativecommons.org/licenses/by-sa/4.0/
20 original, unmodified WAV recordings: 0 to 9, speakers jackson and nicolas, take 0.
See manifest.json for the exact file URLs, text, speaker IDs, language, sample rates and SHA-256 checksums.
The original recordings remain available under CC BY-SA 4.0. No endorsement is implied.

Eight original Mandarin syllable MP3s (ma1–4, ba1–4) from
https://github.com/davinfifield/mp3-chinese-pinyin-sound
The repository publishes the Unlicense. See PINYIN-LICENSE.txt and tones.json.
Speakers are not identified. These examples illustrate tone patterns.
