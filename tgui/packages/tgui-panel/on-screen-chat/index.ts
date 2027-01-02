import './style.scss';

import { createFeed, positionFeed } from './feed';

const feed = createFeed((visible) => {
  Byond.winset(Byond.windowId, 'is-visible', visible);
});
document.body.append(feed.element);

// Check the local cursor only while a Watch or Follow link is present.
const HIT_TEST_INTERVAL = 32;
const POINTER_REPLY_TIMEOUT = 250;
let pointerTimer: number | undefined;
let interactive = false;
function setInteractive(enabled: boolean) {
  if (interactive !== enabled) {
    interactive = enabled;
    Byond.winset(Byond.windowId, 'is-disabled', !enabled);
  }
}

function syncPointerPolling() {
  if (!feed.element.querySelector('button')) {
    window.clearTimeout(pointerTimer);
    pointerTimer = undefined;
    setInteractive(false);
  } else if (pointerTimer === undefined) {
    checkPointer();
  }
}

function checkPointer() {
  pointerTimer = window.setTimeout(() => {
    setInteractive(false);
    checkPointer();
  }, POINTER_REPLY_TIMEOUT);

  Byond.call('winget', {
    id: Byond.windowId,
    property: 'mouse-pos',
    callback: 'window.onChatPointer',
  });
}

function onChatPointer(properties: { 'mouse-pos'?: { x: number; y: number } }) {
  // The last link may have expired while the request was in progress.
  if (pointerTimer === undefined) {
    return;
  }
  window.clearTimeout(pointerTimer);
  pointerTimer = window.setTimeout(checkPointer, HIT_TEST_INTERVAL);
  const position = properties['mouse-pos'];
  const scale = window.devicePixelRatio;
  const target =
    position &&
    document.elementFromPoint(position.x / scale, position.y / scale);
  setInteractive(target instanceof HTMLButtonElement);
}

Object.assign(window, { onChatPointer });

feed.element.addEventListener('animationend', syncPointerPolling);
feed.element.addEventListener('pointerout', () => setInteractive(false));
feed.element.addEventListener('click', (event) => {
  const button = event.target;
  if (button instanceof HTMLButtonElement && button.dataset.watchTarget) {
    Byond.sendMessage('watch', button.dataset.watchTarget);
    Byond.winset('map', 'focus', true);
  }
});

Byond.subscribe((type, payload) => {
  if (type === 'position') {
    Byond.winget('mapwindow.map', 'size').then((size) => {
      Byond.winset(Byond.windowId, {
        ...positionFeed(feed.element, payload, size),
        'is-disabled': !interactive,
      });
    });
    return;
  }
  feed.receive(type, payload);
  syncPointerPolling();
});
