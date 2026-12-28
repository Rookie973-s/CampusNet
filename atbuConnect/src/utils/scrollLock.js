/**
 * Reference-counted body scroll lock.
 * Safe when multiple modals/drawers transition in the same tick (e.g. MobileDrawer -> AuthModal
 * or GuestPrompt -> AuthModal): never captures "hidden" as the previous state and never leaves
 * the page permanently frozen.
 */
let lockCount = 0;
let savedScrollY = 0;
let isFixedLocked = false;

export function lockBodyScroll({ freezePosition = false } = {}) {
  if (typeof document === "undefined") return () => {};
  let released = false;

  if (lockCount === 0) {
    savedScrollY = window.scrollY || window.pageYOffset || document.documentElement.scrollTop || 0;
    const sbw = window.innerWidth - document.documentElement.clientWidth;
    document.body.style.overflow = "hidden";
    if (sbw > 0) document.body.style.paddingRight = `${sbw}px`;
    if (freezePosition) {
      isFixedLocked = true;
      document.documentElement.style.overscrollBehavior = "none";
      document.body.style.position = "fixed";
      document.body.style.top = `-${savedScrollY}px`;
      document.body.style.left = "0";
      document.body.style.right = "0";
      document.body.style.width = "100%";
    }
  } else if (freezePosition && !isFixedLocked) {
    isFixedLocked = true;
    document.documentElement.style.overscrollBehavior = "none";
    document.body.style.position = "fixed";
    document.body.style.top = `-${savedScrollY}px`;
    document.body.style.left = "0";
    document.body.style.right = "0";
    document.body.style.width = "100%";
  }

  lockCount += 1;

  return function unlock() {
    if (released) return;
    released = true;
    lockCount = Math.max(0, lockCount - 1);
    if (lockCount === 0) {
      _clearStyles();
    }
  };
}

function _clearStyles() {
  if (typeof document === "undefined") return;
  const restoreY = isFixedLocked ? savedScrollY : null;
  isFixedLocked = false;
  document.documentElement.style.overscrollBehavior = "";
  document.body.style.position = "";
  document.body.style.top = "";
  document.body.style.left = "";
  document.body.style.right = "";
  document.body.style.width = "";
  document.body.style.overflow = "";
  document.body.style.paddingRight = "";
  if (restoreY !== null && restoreY > 0) {
    window.scrollTo(0, restoreY);
  }
}

export function resetBodyScrollLock() {
  lockCount = 0;
  _clearStyles();
}
