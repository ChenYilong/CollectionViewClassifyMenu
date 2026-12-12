import { image } from '@kit.ImageKit';
import { CYLImage, CYLImageIsSymbol } from './CYLTypes';
import { CYLSize } from './CYLTypes';
import { CYLUIContext } from './CYLUIContext';

/** `ResourceType.RAWFILE`. */
const RESOURCE_TYPE_RAWFILE: number = 30000;

/** Reads an image's own size, vp; undefined when it cannot be read. Replaced in tests, which cannot decode images. */
export type CYLImageSizeReader = (source: CYLImage) => CYLSize | undefined;

/**
 * An image's own size (`CYLMenuDataSource.menuKeepsImageSizeForItem`): iOS reads `UIImage.size`; here the pixel size is
 * read with `@ohos.multimedia.image` and divided by the display density. Each image is read once.
 */
export class CYLImageOwnSize {
  /** Replaced in tests. */
  static reader: CYLImageSizeReader = readWithImageKit;
  /** A size, or undefined for an image that cannot be read: it is not read again (PR #76 review). */
  private static readonly cache: Map<string, CYLSize | undefined> = new Map<string, CYLSize | undefined>();

  /** The size of `source`, or undefined for an image without a readable size (a symbol, a missing file). */
  static sizeOf(source: CYLImage | undefined): CYLSize | undefined {
    if (source === undefined) {
      return undefined;
    }
    const key = CYLImageOwnSize.keyOf(source);
    if (key !== undefined) {
      if (CYLImageOwnSize.cache.has(key)) {
        return CYLImageOwnSize.cache.get(key);
      }
    }
    const read = CYLImageOwnSize.reader(source);
    const size = read === undefined || read.width <= 0 || read.height <= 0 ? undefined : read;
    if (key !== undefined) {
      CYLImageOwnSize.cache.set(key, size);
    }
    return size;
  }

  static clearCache(): void {
    CYLImageOwnSize.cache.clear();
  }

  /** What tells two images apart in the cache; undefined for a pixel map (read each time, it is cheap). */
  private static keyOf(source: CYLImage): string | undefined {
    if (typeof source === 'string') {
      return `s:${source}`;
    }
    const resource = source as Resource;
    if (resource.bundleName === undefined) {
      return undefined;
    }
    return `r:${resource.bundleName}:${resource.moduleName}:${resource.id}:${(resource.params ?? []).join(',')}`;
  }
}

function toVp(info: image.ImageInfo): CYLSize | undefined {
  if (info.size.width <= 0 || info.size.height <= 0) {
    return undefined;
  }
  return new CYLSize(CYLUIContext.px2vp(info.size.width), CYLUIContext.px2vp(info.size.height));
}

function readFromSource(source: image.ImageSource): CYLSize | undefined {
  try {
    return toVp(source.getImageInfoSync());
  } finally {
    source.release();
  }
}

function readWithImageKit(source: CYLImage): CYLSize | undefined {
  try {
    if (CYLImageIsSymbol(source)) {
      return undefined;
    }
    if (typeof source === 'string') {
      return readFromSource(image.createImageSource(source.startsWith('file://') ? source.substring(7) : source));
    }
    const resource = source as Resource;
    if (resource.bundleName === undefined) {
      return toVp((source as image.PixelMap).getImageInfoSync());
    }
    const manager = CYLUIContext.hostContext().resourceManager;
    const bytes: Uint8Array = resource.type === RESOURCE_TYPE_RAWFILE ?
    manager.getRawFileContentSync(String(resource.params?.[0] ?? '')) : manager.getMediaContentSync(resource);
    const buffer = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer;
    return readFromSource(image.createImageSource(buffer));
  } catch (error) {
    return undefined;
  }
}
