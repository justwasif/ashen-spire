"""Regenerates Kaela Voss's hero voice lines through the ElevenLabs HTTP API.

Reads ELEVENLABS_API_KEY from .env.local and never prints it. Writes
assets/audio/voice/kaela_*.mp3 and refreshes the voice section of assets/audio/lines.md.
"""
from pathlib import Path
import json
import urllib.request
import urllib.error

ROOT = Path(__file__).resolve().parent.parent
VOICE = ROOT / 'assets/audio/voice'
VOICE_ID = 'pFZP5JQG7iQjIQuC4Bku'
LINES = {
    'kaela_enter': "So this is the Ashen Spire. Let's see how high it goes.",
    'kaela_kill': 'First blood. The Spire remembers.',
    'kaela_bind': 'Rise. You fight for me now.',
    'kaela_warden': 'Big horned bastard. Good. I like a challenge.',
    'kaela_vharok': 'Vharok. Your chapel burns tonight.',
}


def read_key() -> str:
    for line in (ROOT / '.env.local').read_text().splitlines():
        key, sep, value = line.partition('=')
        if sep and key.strip() == 'ELEVENLABS_API_KEY':
            return value.strip().strip('"\'')
    raise SystemExit('ELEVENLABS_API_KEY is absent; no request made')


def main() -> None:
    key = read_key()
    VOICE.mkdir(parents=True, exist_ok=True)
    failed = 0
    for name, text in LINES.items():
        path = VOICE / (name + '.mp3')
        payload = {'text': text, 'model_id': 'eleven_multilingual_v2',
                   'voice_settings': {'stability': 0.7, 'similarity_boost': 0.7}}
        request = urllib.request.Request(
            'https://api.elevenlabs.io/v1/text-to-speech/' + VOICE_ID,
            data=json.dumps(payload).encode(),
            headers={'xi-api-key': key, 'Content-Type': 'application/json', 'Accept': 'audio/mpeg'})
        try:
            with urllib.request.urlopen(request, timeout=90) as response:
                assert response.status == 200
                assert 'audio' in response.headers.get('Content-Type', '')
                blob = response.read()
            assert len(blob) > 1000
            path.write_bytes(blob)
            print('SAVED', path.name, len(blob), flush=True)
        except urllib.error.HTTPError as error:
            failed += 1
            print('HTTP_ERROR', error.code, path.name, flush=True)
            if error.code in (401, 402, 429):
                break
    lines = ['# Cached voice lines', '', 'Hero: Kaela Voss (ElevenLabs voice Lily, pFZP5JQG7iQjIQuC4Bku).', '']
    lines += [f'- **{name}**: {text}' for name, text in LINES.items()]
    (ROOT / 'assets/audio/lines.md').write_text('\n'.join(lines) + '\n')
    print('KAELA_VOICE_COMPLETE', 'failures=' + str(failed), flush=True)


if __name__ == '__main__':
    main()
