import { toPoints } from './toPoints.js';

/**
 * Get the frame of a page element, in points
 * @param {object} pageElement - Page element of the API, with its size and transform
 * @returns {object} The frame, as { position: { x, y }, size: { width, height } }. The scale of the transform is applied to the size
 */
export function toFrame(pageElement) {
  const { size, transform } = pageElement;
  const { unit } = transform;

  return {
    position: {
      x: toPoints({ magnitude: transform.translateX ?? 0, unit }),
      y: toPoints({ magnitude: transform.translateY ?? 0, unit }),
    },
    size: {
      width: toPoints(size.width) * (transform.scaleX ?? 1),
      height: toPoints(size.height) * (transform.scaleY ?? 1),
    },
  };
}
