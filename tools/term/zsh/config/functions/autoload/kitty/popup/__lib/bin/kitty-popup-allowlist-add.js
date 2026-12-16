// The helper lookup only needs node builtins, so it starts before the heavy
// modules (firost) are loaded, and both run in parallel
const { popupScreenHelper } = await import('../popupScreenHelper.js');
const helper = popupScreenHelper();

const { popupAllowlistAdd } = await import('../popupAllowlistAdd.js');
await popupAllowlistAdd({ helper });
