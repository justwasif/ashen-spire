async function refineMerchantProps() {
  const fs = require('fs');
  const root = '/home/juswasif/mel-projects/mel_desktop_build/ashen-spire/assets/props/';
  const palettes = {
    rusted_kris: ['#aaa0a0', '#45323e', '#937751'],
    fang_of_the_hollow: ['#e0d8c7', '#44353d', '#9d825d'],
    nightglass_edge: ['#8275b1', '#30283d', '#a99fc3'],
    vowbreaker: ['#c4ced9', '#9253cc', '#d4b878'],
    health_potion: ['#b93654', '#c4a56b', '#69503f'],
    mana_potion: ['#347bc8', '#c4a56b', '#69503f'],
    shadow_ember: ['#a365e1', '#c4a56b', '#443455'],
  };
  const results = [];
  for (const [id, colors] of Object.entries(palettes)) {
    const path = root + id + '.bbmodel';
    Codecs.project.load(JSON.parse(fs.readFileSync(path, 'utf8')), {path});
    Undo.initEdit({elements: Outliner.elements.slice(), textures: Texture.all.slice(), bitmap: true});
    for (let index = 0; index < Texture.all.length; index++) {
      const texture = Texture.all[index];
      const canvas = document.createElement('canvas');
      canvas.width = canvas.height = 16;
      const ctx = canvas.getContext('2d');
      ctx.fillStyle = colors[index];
      ctx.fillRect(0, 0, 16, 16);
      ctx.fillStyle = 'rgba(255,255,255,0.13)';
      ctx.fillRect(0, 0, 3, 16);
      ctx.fillRect(4, 0, 12, 2);
      ctx.fillStyle = 'rgba(0,0,0,0.18)';
      ctx.fillRect(12, 2, 4, 14);
      if (index === 1) {
        for (let y = 3; y < 16; y += 4) ctx.fillRect(0, y, 16, 1);
      }
      const source = canvas.toDataURL('image/png');
      texture.fromDataURL(source);
      await new Promise((resolve, reject) => {
        if (texture.img.complete && texture.img.naturalWidth) resolve();
        else { texture.img.addEventListener('load', resolve, {once: true}); texture.img.addEventListener('error', reject, {once: true}); }
      });
      fs.writeFileSync(root + id + '_' + index + '.png', Buffer.from(source.split(',')[1], 'base64'));
    }
    if (id.endsWith('potion')) {
      const seal = new Cube({name: 'Merchant wax sigil', from: [-0.8, 4.1, -2.15], to: [0.8, 5.9, -1.9], autouv: 0}).init();
      for (const face of Object.values(seal.faces)) {face.texture = Texture.all[1].uuid; face.uv = [0,0,16,16];}
    }
    Undo.finishEdit('Refine merchant palette and fittings');
    Canvas.updateAll();
    fs.writeFileSync(path, Codecs.project.compile());
    const glb = await Codecs.gltf.compile({encoding: 'binary', scale: 32, embed_textures: true, animations: false});
    fs.writeFileSync(root + id + '.glb', Buffer.from(glb));
    Project.saved = true;
    results.push({id, elements: Outliner.elements.length, bytes: glb.byteLength, textures: Texture.all.map(t => [t.width,t.height])});
    await Project.close();
  }
  return results;
}
refineMerchantProps();
