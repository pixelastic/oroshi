const EMU_PER_POINT = 12700;

/**
 * Convert a dimension of the API to points
 * @param {object} dimension - Dimension of the API, as { magnitude, unit } in EMU or PT
 * @returns {number} The dimension in points
 */
export function toPoints(dimension) {
  const { magnitude, unit } = dimension;
  return unit === 'PT' ? magnitude : magnitude / EMU_PER_POINT;
}
