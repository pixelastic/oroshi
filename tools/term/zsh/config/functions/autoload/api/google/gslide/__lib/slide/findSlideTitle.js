import { _ } from 'golgoth';

/**
 * Find the title of a Slide: the text of the text Element closest to the
 * top-left corner, among the ones whose frame is inside the page
 * @param {object[]} elements - Elements of the Slide, in points
 * @param {object} pageSize - Size of the page, as { width, height } in points
 * @returns {string|undefined} The text, or nothing when no Element qualifies
 */
export function findSlideTitle(elements, pageSize) {
  const candidates = _.filter(elements, (element) => {
    if (element.type !== 'text') {
      return false;
    }
    if (!_.trim(element.text?.content)) {
      return false;
    }
    const { position, size } = element;
    return (
      position.x >= 0 &&
      position.y >= 0 &&
      position.x + size.width <= pageSize.width &&
      position.y + size.height <= pageSize.height
    );
  });

  const closest = _.minBy(candidates, ({ position }) =>
    Math.hypot(position.x, position.y),
  );
  return closest?.text.content;
}
