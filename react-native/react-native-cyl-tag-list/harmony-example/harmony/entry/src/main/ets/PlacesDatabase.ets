/*
 * PlacesDatabase.ets
 * Puts the shared database (cyl_places.sqlite, docs/cross-platform.md) where op-sqlite opens it, once: the
 * OpenHarmony port's moveAssetsDatabase copies databaseDir onto itself, so the app copies the rawfile itself.
 */
import { fileIo as fs } from '@kit.CoreFileKit';

export async function installPlacesDatabase(context: Context): Promise<void> {
  const name = 'cyl_places.sqlite';
  const target = `${context.databaseDir}/${name}`;
  if (await fs.access(target)) {
    return;
  }
  const bytes: Uint8Array = await context.resourceManager.getRawFileContent(name);
  // Renamed into place after a full write, so a stopped copy never leaves half a database.
  const temp: string = target + '.tmp';
  const file: fs.File = await fs.open(temp, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
  try {
    const written: number = await fs.write(file.fd, bytes.buffer);
    if (written !== bytes.byteLength) {
      throw new Error('Incomplete database copy');
    }
  } finally {
    await fs.close(file);
  }
  await fs.rename(temp, target);
}
