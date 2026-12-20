import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const appDir = path.dirname(fileURLToPath(import.meta.url));

// Prefer a freshly compiled app. Older checkouts also ship a bundle in the root.
export function resolveWebDir(root = appDir) {
  return [
    path.join(root, 'build', 'web'),
    path.join(root, 'web_dist'),
    path.resolve(root, '..', 'web_dist'),
  ].find((dir) =>
    ['index.html', 'flutter_bootstrap.js', 'main.dart.js'].every((name) =>
      fs.statSync(path.join(dir, name), { throwIfNoEntry: false })?.isFile()
    )
  );
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const bundle = resolveWebDir();
  if (!bundle) {
    console.error('Missing Flutter bundle. Run flutter build web from flutter_app.');
    process.exitCode = 1;
  } else {
    console.log('Mestra web bundle ready', path.relative(process.cwd(), bundle));
  }
}
