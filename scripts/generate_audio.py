"""Offline audio asset builder. Credentials stay in .env.local, never in output."""
from pathlib import Path
import json
import urllib.request
import urllib.error

ROOT = Path(__file__).resolve().parents[1]
VOICE = ROOT / 'assets/audio/voice'
SFX = ROOT / 'assets/audio/sfx'
LINES = {
    'intro': ('nPczCjzI2devNBz1zQrb', 'A Gate has chosen you. Enter the Ashen Spire.'),
    'level_up': ('nPczCjzI2devNBz1zQrb', 'Level up.'),
    'bind_success': ('nPczCjzI2devNBz1zQrb', 'Bind succeeded.'),
    'bind_fail': ('nPczCjzI2devNBz1zQrb', 'Bind failed.'),
    'floor_clear': ('nPczCjzI2devNBz1zQrb', 'Floor cleared.'),
    'new_skill': ('nPczCjzI2devNBz1zQrb', 'New skill.'),
    'kael_enter': ('IKne3meq5aSn9XLyUdCD', "So this is the Ashen Spire. Let's see how high it goes."),
    'kael_kill': ('IKne3meq5aSn9XLyUdCD', 'First blood. The Spire remembers.'),
    'kael_bind': ('IKne3meq5aSn9XLyUdCD', 'Rise. You fight for me now.'),
    'kael_warden': ('IKne3meq5aSn9XLyUdCD', 'Big horned bastard. Good. I like a challenge.'),
    'kael_vharok': ('IKne3meq5aSn9XLyUdCD', 'Vharok. Your chapel burns tonight.'),
    'merchant': ('JBFqnCBsd6RMkjVDRZzb', 'Souls for trade, hunter. Spend them well.'),
    'thanks': ('JBFqnCBsd6RMkjVDRZzb', 'Thank you.'),
    'warden_enter': ('pNInz6obpgDQGcFmaJgB', 'Another climber. You will feed the Spire.'),
    'warden_attack': ('pNInz6obpgDQGcFmaJgB', 'Break.'),
    'warden_death': ('pNInz6obpgDQGcFmaJgB', 'No. The door opens.'),
    'vharok_enter': ('pqHfZKP75CvOlQylNhV4', 'You walk into my cathedral, hunter. Foolish.'),
    'vharok_phase': ('pqHfZKP75CvOlQylNhV4', 'Burn with the rest.'),
    'vharok_death': ('pqHfZKP75CvOlQylNhV4', 'The Spire is eternal.'),
}
EFFECTS = {
    'door': 'Massive ancient stone double door grinding open, deep stone rumble, dark fantasy, no music',
    'dagger_swing': 'Single fast steel dagger swoosh followed by sharp metal impact, close combat, no speech or music',
    'dodge': 'Fast cloth roll and leather scrape over stone, single dodge movement, no music',
    'coin': 'Several small gold coins clinking on stone, bright short pickup sound, no music',
    'potion': 'Uncork a glass vial then drink a magical potion, short bubbling gulp, no speech or music',
    'bind': 'Dark spectral smoke rises in a swirling magical vortex, shadow soul materialising, no music',
    'heavy': 'Heavy blade stabbing armour with a resonant low impact, no music',
    'step': 'One boot footstep on rough stone floor, no music',
    'fire': 'Demonic fire wave bursts forward with a deep roar and crackling flame, no music',
    'shadow_step': 'Fast shadow magic teleport, airy low whoosh and violet crystalline shimmer, no music or speech',
    'fang_flurry': 'Eight very rapid dagger swishes and metallic stab impacts, no music or speech',
    'dagger_throw': 'Spectral blade spinning through air then returning with a sharp whistle, no music or speech',
    'umbral_rend': 'Deep magical tear followed by two enormous crossing sword slashes, no music or speech',
    'shadow_rise': 'Dark spectral creature rising out of smoke, low rumble with ghostly shimmer, no music or speech',
    'imp': 'Small vicious imp screeching once, raspy demonic creature, no music or speech',
    'ghoul': 'Large undead ghoul growling once, low guttural monster, no music or speech',
    'hound': 'One aggressive demonic hound bark with fiery breath, no music or speech',
    'archer': 'Wooden longbow drawing and releasing a single arrow, no music or speech',
    'warden_slam': 'Huge halberd smashing a stone floor, low demonic roar and rock debris, no music or speech',
    'level_chime': 'Short ascending crystalline magical level up chime, no speech',
}

def main():
    secret = {}
    for line in (ROOT / '.env.local').read_text().splitlines():
        key, sep, value = line.partition('=')
        if sep:
            secret[key.strip()] = value.strip().strip('"\'')
    key = secret.get('ELEVENLABS_API_KEY')
    if not key:
        raise SystemExit('ELEVENLABS_API_KEY is absent; no request made')
    VOICE.mkdir(parents=True, exist_ok=True)
    SFX.mkdir(parents=True, exist_ok=True)
    (ROOT / 'assets/audio/lines.md').write_text('# Cached voice lines\n\n' + '\n'.join(f'- **{name}** ({voice}): {text}' for name, (voice, text) in LINES.items()) + '\n')
    tasks = [(VOICE / (name + '.mp3'), '/text-to-speech/' + voice, {'text':text, 'model_id':'eleven_multilingual_v2', 'voice_settings':{'stability':0.7, 'similarity_boost':0.7}}) for name, (voice, text) in LINES.items()]
    tasks += [(SFX / (name + '.mp3'), '/sound-generation', {'text':text, 'duration_seconds':3.0 if name == 'door' else 1.5, 'prompt_influence':0.5}) for name, text in EFFECTS.items()]
    failed = 0
    for path, endpoint, payload in tasks:
        if path.exists() and path.stat().st_size > 1000:
            print('CACHED', path.name, flush=True)
            continue
        request = urllib.request.Request('https://api.elevenlabs.io/v1' + endpoint, data=json.dumps(payload).encode(), headers={'xi-api-key':key, 'Content-Type':'application/json', 'Accept':'audio/mpeg'})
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
                print('Stopped to avoid repeated authentication, credit or rate-limit failures.', flush=True)
                break
    print('AUDIO_COMPLETE', 'failures=' + str(failed), flush=True)

if __name__ == '__main__':
    main()
