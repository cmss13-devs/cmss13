const MAX_TRANSMISSIONS = 5;

export function positionFeed(
  element: HTMLElement,
  corner: string,
  size: { x: number; y: number },
) {
  const right = corner.endsWith('Right');
  const bottom = corner.startsWith('Bottom');
  const widthPercent = 40;
  const heightPercent = 31;
  const hudMargin = 15;
  const left = right ? 100 - widthPercent : 0;
  const top = bottom ? 100 - hudMargin - heightPercent : hudMargin;
  const x = Math.round((size.x * left) / 100) + (right ? -8 : 8);
  const y = Math.round((size.y * top) / 100);
  element.classList.toggle('Right', right);
  element.classList.toggle('Bottom', bottom);
  return {
    anchor1: `${left},${top}`,
    anchor2: `${left + widthPercent},${top + heightPercent}`,
    pos: `${x},${y}`,
  };
}

type Transmission = {
  channel: string;
  channelStyle: string;
  isLeader?: boolean;
  sameFireteam?: boolean;
  watchTarget?: string;
  sizeStyle: 'medium' | 'big' | 'large' | null;
  speaker: string;
  message: string;
};

type Announcement = {
  title: string;
  message: string;
  hive: boolean;
};

function transmission({
  channel,
  channelStyle,
  isLeader,
  sameFireteam,
  watchTarget,
  sizeStyle,
  speaker,
  message,
}: Transmission) {
  const line = document.createElement('article');
  line.classList.add('Transmission', channelStyle || 'radio');
  if (isLeader) {
    line.classList.add('RadioLeader');
  }
  if (sameFireteam) {
    line.classList.add('Fireteam');
  }
  if (sizeStyle) {
    line.classList.add(sizeStyle);
  }
  const label = document.createElement('strong');
  label.textContent = channel;
  const name = document.createElement('b');
  name.textContent = speaker;
  const body = document.createElement('span');
  body.textContent = ' › ' + message;
  if (watchTarget) {
    const follow = channelStyle === 'deadsay';
    const watch = document.createElement('button');
    const link = document.createElement('u');
    link.textContent = follow ? 'F' : 'watch';
    watch.append('(', link, ')');
    watch.title = (follow ? 'Follow ' : 'Watch ') + speaker;
    watch.dataset.watchTarget = watchTarget;
    line.append(label, ' ', name, ' ', watch);
  } else {
    const header = document.createElement('header');
    header.append(label, ' ', name);
    line.append(header);
  }
  line.append(body);
  return line;
}

function announcement({ title, message, hive }: Announcement) {
  const banner = document.createElement('aside');
  banner.className = 'Announcement';
  if (hive) {
    banner.classList.add('Hive');
  }
  const heading = document.createElement('header');
  heading.textContent = title;
  const viewport = document.createElement('div');
  const body = document.createElement('p');
  body.textContent = message;
  viewport.append(body);
  banner.append(heading, viewport);
  return banner;
}

export function createFeed(setVisible: (visible: boolean) => void) {
  const element = document.createElement('main');
  const orders = document.createElement('section');
  const messages = document.createElement('section');
  messages.className = 'Messages';
  element.append(orders, messages);

  let visible = false;
  function updateVisibility() {
    const active = !!(orders.childElementCount || messages.childElementCount);
    if (visible !== active) {
      visible = active;
      setVisible(active);
    }
  }

  function receive(type: string, payload: any) {
    switch (type) {
      case 'transmission':
        messages.prepend(transmission(payload));
        if (messages.childElementCount > MAX_TRANSMISSIONS) {
          messages.lastElementChild?.remove();
        }
        break;
      case 'announcement':
        orders.replaceChildren(announcement(payload));
        break;
      case 'clearAnnouncement':
        orders.replaceChildren();
        break;
      case 'clear':
        orders.replaceChildren();
        messages.replaceChildren();
        break;
      default:
        return;
    }
    updateVisibility();
  }

  element.addEventListener('animationend', (event) => {
    if (
      event.target instanceof HTMLElement &&
      event.target.matches('.Transmission, .Announcement')
    ) {
      event.target.remove();
      updateVisibility();
    }
  });
  return { element, receive };
}
