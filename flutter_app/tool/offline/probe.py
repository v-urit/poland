"""Small reproducible integration probe, not a population accuracy estimate."""
import gzip
import json
from pathlib import Path
import subprocess as sp
import tempfile
import re

packs = {
    'en': ('en-es-it-pt', 'en-us', 'I would like a cup of coffee please'),
    'es': ('en-es-it-pt', 'es', 'Me gusta el café con leche'),
    'de': ('fr-de', 'de', 'Ich möchte eine Tasse Tee'),
    'fr': ('fr-de', 'fr-fr', 'Je voudrais une tasse de café'),
    'tr': ('tr-az', 'tr', 'Bir bardak su istiyorum'),
    'ar': ('ar', 'ar', 'أريد كوبا من الماء'),
    'ru': ('en-ru-uk', 'ru', 'Я хочу чашку чая'),
    'hy': ('ka-hy', 'hy', 'Ես սիրում եմ սուրճ'),
    'zh': ('zh', 'cmn', '我想喝一杯茶'),
}
def clean(s):
    return ''.join(re.findall(r'\w+', s.lower()))
def decode(audio):
    data = sp.check_output(['build/probe', str(model), str(vad), 'zh-Hans' if lang == 'zh' else lang], input=audio)
    events = [event for row in data.splitlines() for event in json.loads(row)]
    words = [w['text'] for e in events if e['type']=='commit' for w in e['words']]
    return ' '.join(words), sum(e['type']=='partial' for e in events)

with tempfile.TemporaryDirectory() as work:
    src = Path('build/mestra-asr/src/models')
    vad = Path(work)/'vad'
    vad.write_bytes(gzip.decompress((src/'silero_vad.onnx.gz').read_bytes()))
    model = Path(work)/'model'
    responses = 0
    for lang, (pack, voice, phrase) in packs.items():
        model.write_bytes(gzip.decompress((src/(pack+'.tzf.gz')).read_bytes()))
        silence = bytes(32000)
        if decode(silence)[0]:
            raise RuntimeError('Silence yielded words for '+lang)
        wav = sp.run(['espeak-ng','--stdout','-v',voice,'-s','135',phrase],stdout=sp.PIPE)
        if wav.returncode:
            print('ASR_PROBE',lang,'no synthetic voice')
            continue
        pcm = sp.check_output(['sox','-t','wav','-','-r','16000','-c','1','-b','16','-e','signed-integer','-t','raw','-'],input=wav.stdout)
        text, partials = decode(bytes(6400) + pcm + silence)
        responses += bool(text)
        print('ASR_PROBE', lang, 'exact=',clean(text)==clean(phrase),'partials=',partials,phrase,'=>',text)
    if not responses:
        raise RuntimeError('No transcripts')
