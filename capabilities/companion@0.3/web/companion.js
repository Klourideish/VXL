"use strict";

const screen = document.getElementById("screen");
const connection = document.getElementById("connection");
const themeMeta = document.querySelector('meta[name="theme-color"]');
const root = document.documentElement;
const stores = ["sessionStorage", "localStorage"];
const storageKey = "vxl.companion.session.1";
const themeFields = ["background", "surface", "text", "muted", "accent", "secondary"];
const validColor = /^#[\da-f]{6}$/i;
const qrCode = normalCode(window.location.hash.slice(1));
const androidClient = navigator.userAgentData?.platform === "Android" || /Android/i.test(navigator.userAgent);

let credential = stores.map(readCredential).find((saved) => saved && (!qrCode || saved.code === qrCode));
let roomCode = qrCode || credential?.code || "";
let joinName = credential?.name || "";
let serverTitle = "";
let admission = null;
let pocketAvailable = false;
let socket;
let player;
let revision;
let reconnect;
let reconnectAttempt = 0;
let pending = "";
let terminal = false;
let pageHidden = false;
let noticeText = "";
let entry;
let renderedView;
let timerRecords = [];
let timerTicker;
let lastAction;
let releasePad;

function make(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text) node.textContent = text;
    return node;
}

function normalCode(code) {
    const normalized = code.toUpperCase().replace(/[^A-Z0-9]/g, "");
    return normalized.length === 8 ? normalized : "";
}

function readCredential(storage) {
    try {
        const saved = JSON.parse(window[storage].getItem(storageKey));
        if (typeof saved?.token === "string" && typeof saved.code === "string" && typeof saved.name === "string") return saved;
    } catch {
        // Storage may be unavailable on a private or temporary browser tab.
    }
    return null;
}

function remember(token) {
    credential = { token, code: roomCode, name: joinName };
    for (const storage of stores) {
        try {
            window[storage].setItem(storageKey, JSON.stringify(credential));
        } catch {
            // The connected page can still resume while it remains open.
        }
    }
}

function forget() {
    if (credential) {
        for (const storage of stores) {
            try {
                if (readCredential(storage)?.token === credential.token) window[storage].removeItem(storageKey);
            } catch {
                // Removing a saved seat is best effort when storage is blocked.
            }
        }
    }
    credential = null;
}

function inkFor(hex) {
    const channels = [1, 3, 5].map((offset) => Number.parseInt(hex.slice(offset, offset + 2), 16) / 255);
    const linear = channels.map((channel) => channel < .04045 ? channel / 12.92 : ((channel + .055) / 1.055) ** 2.4);
    const luminance = .2126 * linear[0] + .7152 * linear[1] + .0722 * linear[2];
    return luminance > .18 ? "#191522" : "#fff8ee";
}

function applyPresentation(game) {
    if (game === "Bluff Society") root.dataset.presentation = "printed-club";
    else if (game === "Deckhouse" || (serverTitle === "Deckhouse" && game === "British Blackjack")) root.dataset.presentation = "deckhouse";
    else delete root.dataset.presentation;
}

function printedClub() {
    return root.dataset.presentation === "printed-club";
}

function deckhousePresentation() {
    return root.dataset.presentation === "deckhouse";
}

function presentationBackground(themeBackground) {
    if (deckhousePresentation()) return "#DBCCF1";
    return themeBackground || (printedClub() ? "#216256" : "#1c1725");
}

function applyTheme(theme) {
    const style = root.style;
    for (const field of themeFields) {
        const value = theme?.[field];
        const color = typeof value === "string" && validColor.test(value) ? value : null;
        if (color) style.setProperty("--" + field, color);
        else style.removeProperty("--" + field);
        if (field === "accent" || field === "secondary") {
            const property = "--" + field + "-ink";
            if (color) style.setProperty(property, inkFor(color));
            else style.removeProperty(property);
        }
    }
    themeMeta.content = presentationBackground(style.getPropertyValue("--background"));
}

function playerColor(node, color) {
    if (typeof color !== "string" || !validColor.test(color)) return;
    node.style.setProperty("--player-color", color);
    node.style.setProperty("--player-ink", inkFor(color));
}

function investigatorPin(id, color) {
    const pin = make("span", "investigator-pin");
    const seat = Number(id) || 1;
    pin.dataset.seat = String(1 + ((seat - 1) % 8));
    pin.setAttribute("aria-hidden", "true");
    playerColor(pin, color);
    pin.append(
        make("span", "pin-face"),
        make("span", "pin-eyes"),
        make("span", "pin-mouth"),
        make("span", "pin-hat")
    );
    return pin;
}

function linkLabel(label, tone) {
    if (connection.textContent !== label) connection.textContent = label;
    connection.dataset.tone = tone || "neutral";
}

function hero(title, eyebrow, description, entryHero) {
    const section = make("section", entryHero ? "hero entry-hero" : "hero");
    if (eyebrow) section.append(make("p", "eyebrow", eyebrow));
    const heading = make("h1", "", title);
    heading.tabIndex = -1;
    section.append(heading);
    if (description) section.append(make("p", "", description));
    return section;
}

function button(label, tone, onClick) {
    const node = make("button", "button", label);
    node.type = "button";
    if (tone) node.dataset.tone = tone;
    if (onClick) node.addEventListener("click", onClick);
    return node;
}

function notice() {
    const node = make("p", "notice", noticeText);
    node.hidden = !noticeText;
    node.setAttribute("role", "status");
    node.dataset.notice = "";
    return node;
}

function setNotice(text) {
    noticeText = text;
    const node = screen.querySelector("[data-notice]");
    if (!node) return;
    node.textContent = text;
    node.hidden = !text;
}

function setTimers(records) {
    timerRecords = records;
    refreshTimers();
}

function clearScreen() {
    entry = null;
    renderedView = null;
    revision = null;
    setTimers([]);
    applyTheme(null);
}

function field(id, title, placeholder, length) {
    const wrapper = make("div", "field");
    const label = make("label", "", title);
    const input = make("input");
    label.htmlFor = id;
    input.id = id;
    input.type = "text";
    input.placeholder = placeholder || "";
    input.maxLength = length;
    input.required = true;
    wrapper.append(label, input);
    return { wrapper, input };
}

function entryScreen() {
    if (!entry) {
        clearScreen();
        const heading = hero(serverTitle || "Join the game", "", "Enter your name and the room code shown on the shared screen.", true);
        const form = make("form", "entry-form");
        const name = field("player-name", "Your name", "e.g. Casey", 24);
        name.input.autocomplete = "nickname";
        name.input.autocapitalize = "words";
        name.input.enterKeyHint = "next";
        name.input.value = joinName;

        const code = field("room-code", "Room code", "Eight letters or digits", 8);
        code.input.className = "room-code";
        code.input.autocomplete = "off";
        code.input.autocapitalize = "characters";
        code.input.spellcheck = false;
        code.input.enterKeyHint = "go";
        code.input.pattern = "[A-Za-z0-9]{8}";
        code.input.value = roomCode;
        code.input.addEventListener("input", () => {
            code.input.value = code.input.value.toUpperCase().replace(/[^A-Z0-9]/g, "");
            updateEntry();
        });

        const submit = button("Join the room");
        submit.type = "submit";
        form.append(name.wrapper, code.wrapper, submit);
        form.addEventListener("submit", (event) => {
            event.preventDefault();
            const nameValue = name.input.value.trim();
            const codeValue = normalCode(code.input.value);
            if (!nameValue || !codeValue) {
                setNotice("Enter your name and the eight-character room code.");
                return;
            }
            if (pending || !transmit({ type: "join", name: nameValue, code: codeValue })) return;
            joinName = nameValue;
            roomCode = codeValue;
            pending = "join";
            setNotice("");
            updateEntry();
        });

        const pocket = make("div", "pocket-entry");
        const openPocket = make("a", "button", "Open in VXL Pocket");
        const downloadPocket = make("a", "button", "Download VXL Pocket");
        downloadPocket.href = "/pocket.apk";
        downloadPocket.dataset.tone = "secondary";
        pocket.append(openPocket, downloadPocket);
        screen.replaceChildren(heading, pocket, form, notice(), make("p", "footnote", "Stay on the same local network as the host."));
        entry = { heading: heading.querySelector("h1"), submit, code: code.input, pocket, openPocket, downloadPocket };
    }
    updateEntry();
}

function updateEntry() {
    if (!entry) return;
    const title = serverTitle || "Join the game";
    if (entry.heading.textContent !== title) entry.heading.textContent = title;
    entry.submit.disabled = Boolean(pending) || admission === false || socket?.readyState !== WebSocket.OPEN;
    if (pending === "join") entry.submit.textContent = "Joining…";
    else if (admission === false) entry.submit.textContent = "Room locked";
    else entry.submit.textContent = "Join the room";
    const code = normalCode(entry.code.value);
    entry.pocket.hidden = !androidClient || (!code && !pocketAvailable);
    entry.openPocket.hidden = !code;
    if (code) entry.openPocket.href = `vxlpocket://${location.host}/${code}`;
    else entry.openPocket.removeAttribute("href");
    entry.downloadPocket.hidden = !pocketAvailable;
}

function recoveryScreen() {
    clearScreen();
    const ended = terminal;
    const title = ended ? "Session closed" : "Finding your seat";
    const description = ended ? "You can check the room again or scan a new host code." :
        "Keep this page open. Your seat will return when the host is reachable.";
    const retry = button(ended ? "Check room again" : "Reconnect now", "secondary", () => {
        terminal = false;
        reconnectAttempt = 0;
        setNotice("");
        if (socket && socket.readyState < WebSocket.CLOSING) socket.close();
        else dial();
    });
    retry.classList.add("recovery-action");
    screen.replaceChildren(hero(title, serverTitle, description), notice(), retry);
}

function seatScreen() {
    clearScreen();
    screen.replaceChildren(
        hero("You’re in", serverTitle, "Look to the shared screen while the host gets ready."),
        notice(),
        identity()
    );
}

function identity() {
    const footer = make("footer", "player");
    const info = make("div", "player-identity");
    let avatar;
    if (printedClub()) {
        avatar = investigatorPin(player.id, player.color);
    } else {
        avatar = make("span", "avatar", Array.from(player.name)[0] || "?");
        avatar.setAttribute("aria-hidden", "true");
        playerColor(avatar, player.color);
    }
    info.append(avatar, make("span", "player-name", player.name));

    const leave = make("button", "leave", "Leave room");
    leave.type = "button";
    leave.dataset.focusKey = "leave-room";
    leave.addEventListener("click", () => {
        if (pending || !transmit({ type: "leave" })) return;
        pending = "leave";
        forget();
        player = null;
        setNotice("");
        entryScreen();
    });
    footer.append(info, leave);
    return footer;
}

function transmit(message) {
    if (socket?.readyState !== WebSocket.OPEN || socket.bufferedAmount > 8192) return false;
    try {
        socket.send(JSON.stringify(message));
        return true;
    } catch {
        return false;
    }
}

function action(actionName, value) {
    if (!player || typeof actionName !== "string" || !Number.isSafeInteger(revision)) return;
    const now = performance.now();
    const key = JSON.stringify([revision, actionName, value]);
    if (lastAction?.key === key && now - lastAction.at < 350) return;
    const message = { type: "action", revision, action: actionName };
    if (typeof value === "string") message.value = value;
    if (transmit(message)) {
        lastAction = { key, at: now };
        setNotice("");
    }
}

function gamePad(definition) {
    if (definition?.version !== 1 || typeof definition.action !== "string") return null;
    const surface = make("div", "play-pad");
    const stick = make("button", "play-stick");
    stick.setAttribute("aria-label", "Move and aim");
    stick.type = "button";
    const knob = make("span", "play-knob");
    stick.append(knob);
    surface.append(stick);
    let x = 0, y = 0, buttons = 0, last = 0, sent = "", timer;
    let stickId = null;
    const pressed = new Map();

    function sample(force = false) {
        if (!surface.isConnected || document.hidden || !Number.isSafeInteger(revision)) return;
        const now = performance.now();
        const key = `${x},${y},${buttons}`;
        if ((!force && now - last < 36) || (key === sent && now - last < 240)) return;
        if (transmit({type: "pad", action: definition.action, revision, x, y, buttons})) {
            sent = key;
            last = now;
        }
    }

    function pump() {
        if (!surface.isConnected) {
            clearInterval(timer);
            timer = undefined;
            return;
        }
        sample();
        if (stickId === null && pressed.size === 0 && sent === "0,0,0") {
            clearInterval(timer);
            timer = undefined;
        }
    }

    function updateStick(event) {
        const rect = stick.getBoundingClientRect();
        const radius = Math.min(rect.width, rect.height) * .36;
        const dx = (event.clientX - rect.left - rect.width / 2) / radius;
        const dy = (event.clientY - rect.top - rect.height / 2) / radius;
        const norm = Math.max(1, Math.hypot(dx, dy));
        x = Math.round(dx / norm * 100);
        y = Math.round(dy / norm * 100);
        knob.style.translate = `${x * .57}% ${y * .57}%`;
    }

    function capture(node, event) {
        event.preventDefault();
        node.setPointerCapture(event.pointerId);
        if (timer === undefined) timer = setInterval(pump, 38);
    }

    stick.addEventListener("pointerdown", (event) => {
        if (stickId !== null) return;
        stickId = event.pointerId;
        capture(stick, event);
        updateStick(event);
        sample(true);
    });
    stick.addEventListener("pointermove", (event) => {
        if (stickId === event.pointerId) updateStick(event);
    });
    for (const kind of ["pointerup", "pointercancel", "lostpointercapture"]) {
        stick.addEventListener(kind, (event) => {
            if (stickId !== event.pointerId) return;
            stickId = null;
            x = y = 0;
            knob.style.translate = "0 0";
            sample(true);
        });
    }

    const controls = make("div", "play-pad-buttons");
    for (const control of definition.buttons ?? []) {
        if (![1, 2, 4].includes(control.bit) || typeof control.label !== "string") continue;
        const node = make("button", "play-paddle", control.label);
        node.type = "button";
        node.dataset.bit = control.bit;
        node.addEventListener("pointerdown", (event) => {
            capture(node, event);
            pressed.set(event.pointerId, control.bit);
            buttons |= control.bit;
            node.classList.add("is-held");
            sample(true);
        });
        for (const kind of ["pointerup", "pointercancel", "lostpointercapture"]) {
            node.addEventListener(kind, (event) => {
                if (!pressed.delete(event.pointerId)) return;
                buttons = 0;
                for (const bit of pressed.values()) buttons |= bit;
                node.classList.toggle("is-held", Boolean(buttons & control.bit));
                sample(true);
            });
        }
        controls.append(node);
    }
    surface.append(controls);
    releasePad = () => {
        if (x || y || buttons) {
            x = y = buttons = 0;
            stickId = null;
            pressed.clear();
            knob.style.translate = "0 0";
            for (const node of controls.children) node.classList.remove("is-held");
            sample(true);
        }
        clearInterval(timer);
        timer = undefined;
    };
    return surface;
}

function statusNode(data) {
    const status = make("p", "status", data.text);
    if (data.tone) status.dataset.tone = data.tone;
    return status;
}

function timerNode(data, key, previous, records) {
    const wrapper = make("div", "timer");
    const label = make("span", "timer-label", data.label || "Time left");
    const value = make("span", "timer-value");
    wrapper.setAttribute("role", "timer");
    wrapper.append(label, value);
    const prior = previous.get(key);
    records.push({ key, wrapper, value, seconds: prior?.seconds ?? NaN, deadline: prior?.deadline ?? 0 });
    return wrapper;
}

function refreshTimers() {
    if (timerTicker) window.clearTimeout(timerTicker);
    timerTicker = null;
    const now = performance.now();
    let nextChange = Infinity;
    for (const record of timerRecords) {
        const remaining = Math.max(0, record.deadline - now);
        const seconds = Math.ceil(remaining / 1000);
        const minutes = Math.floor(seconds / 60);
        const time = minutes + ":" + String(seconds % 60).padStart(2, "0");
        if (record.value.textContent !== time) record.value.textContent = time;
        const urgent = String(seconds <= 8);
        if (record.wrapper.dataset.urgent !== urgent) record.wrapper.dataset.urgent = urgent;
        if (seconds > 0) nextChange = Math.min(nextChange, remaining - (seconds - 1) * 1000);
    }
    if (Number.isFinite(nextChange)) timerTicker = window.setTimeout(refreshTimers, nextChange + 5);
}

function updateTimers(view, elements, records) {
    const now = performance.now();
    for (const record of records) {
        const definition = record.key === "main" ? view.timer : elements[record.key];
        const seconds = Math.max(0, Math.min(3600, Number(definition.seconds) || 0));
        if (record.seconds !== seconds) {
            record.seconds = seconds;
            record.deadline = now + seconds * 1000;
        }
    }
}

function cardFace(label) {
    const match = /^(✓ )?(A|[2-9]|10|J|Q|K)([♠♥♣♦])$/u.exec(label);
    if (!match) return null;
    const [, selected, rank, suit] = match;
    const face = make("span", "deckhouse-card-face");
    if (suit === "♥" || suit === "♦") face.classList.add("deckhouse-red-suit");
    face.append(make("span", "deckhouse-card-rank", rank), make("span", "deckhouse-card-suit", suit));
    return {face, selected: Boolean(selected), name: rank + suit};
}

function deckhousePrivate(card, control) {
    if (!deckhousePresentation()) return null;
    const tray = control.label === "Combination tray";
    if (!tray && control.label !== "Your hand") return null;
    card.dataset.deckhousePanel = tray ? "tray" : "hand";
    const text = String(control.text ?? "").trim();
    if (!text) return null;
    const items = text.split(tray ? /\s*→\s*/u : /\s+/u);
    const cards = items.map(cardFace);
    if (!cards[0] || cards.some((face, index) => !face && !/^\+\d+ cards$/u.test(items[index]))) return null;
    const row = make("ul", "deckhouse-card-row");
    row.dataset.deckhouseScroll = tray ? "tray" : "private-hand";
    for (const [index, card] of cards.entries()) {
        const item = make("li", card ? "deckhouse-held-card" : "deckhouse-more-cards", card ? null : items[index]);
        if (card) item.append(card.face);
        row.append(item);
    }
    return row;
}

function grid(control, index) {
    const group = make("section", "choice-group");
    group.dataset.type = control.type;
    const isDeckhouseHand = deckhousePresentation() && control.label === "Your hand";
    if (isDeckhouseHand) group.dataset.deckhousePanel = "hand";
    if (control.label) {
        const label = make("h2", "group-label", control.label);
        label.id = "group-" + index;
        group.setAttribute("aria-labelledby", label.id);
        group.append(label);
    }
    const list = make("ul", "choices");
    if (isDeckhouseHand) list.dataset.deckhouseScroll = "hand-" + index;
    for (const option of Array.isArray(control.options) ? control.options : []) {
        const item = make("li", "choice");
        const implied = option.action || control.action;
        const value = option.value ?? option.label;
        const target = make(implied ? "button" : "div", implied ? "option" : "option is-display");
        if (implied) {
            target.type = "button";
            target.disabled = Boolean(option.disabled);
            target.dataset.focusKey = JSON.stringify(["option", implied, value]);
            target.addEventListener("click", () => action(implied, value));
        }
        if (printedClub() && control.type === "vote") {
            target.append(investigatorPin(option.value, option.color));
        } else if (typeof option.color === "string" && validColor.test(option.color)) {
            const dot = make("span", "chip-dot");
            dot.setAttribute("aria-hidden", "true");
            playerColor(dot, option.color);
            target.append(dot);
        }
        const card = isDeckhouseHand ? cardFace(option.label) : null;
        const content = make("span", "option-copy", card ? null : option.label);
        if (card) {
            card.face.setAttribute("aria-hidden", "true");
            target.setAttribute("aria-label", card.name);
            if (implied) target.setAttribute("aria-pressed", String(card.selected));
            target.classList.add("deckhouse-card-option");
            content.append(card.face);
        }
        if (option.description) content.append(make("span", "option-description", option.description));
        target.append(content);
        item.append(target);
        list.append(item);
    }
    group.append(list);
    return group;
}

function textEntry(control, index, drafts) {
    const form = make("form", "card entry-control");
    const limit = Math.max(1, Math.min(160, control.maxLength || 80));
    const text = field("control-" + index, control.label, control.placeholder, limit);
    text.input.dataset.focusKey = JSON.stringify(["input", control.action]);
    text.input.value = drafts.get(text.input.dataset.focusKey) || "";
    text.input.autocomplete = "off";
    text.input.enterKeyHint = "send";
    text.input.disabled = Boolean(control.disabled);
    const submit = button(control.submitLabel || "Send");
    submit.type = "submit";
    submit.disabled = Boolean(control.disabled);
    form.addEventListener("submit", (event) => {
        event.preventDefault();
        const value = text.input.value.trim();
        if (value) action(control.action, value);
    });
    form.append(text.wrapper, submit);
    return form;
}

function confirmation(control) {
    const wrapper = make("div", "interface");
    const opener = button(control.label, control.tone, () => {
        wrapper.replaceChildren(panel);
        confirm.focus();
    });
    opener.disabled = Boolean(control.disabled);
    opener.dataset.focusKey = JSON.stringify(["confirm", control.action, control.value]);
    const panel = make("div", "card confirm-panel");
    const actions = make("div", "confirm-actions");
    const back = button("Back", "secondary", () => {
        wrapper.replaceChildren(opener);
        opener.focus();
    });
    const confirm = button("Confirm", "accent", () => {
        action(control.action, control.value);
        wrapper.replaceChildren(opener);
        opener.focus();
    });
    panel.append(make("p", "", control.prompt || "Send this choice?"), actions);
    actions.append(back, confirm);
    wrapper.append(opener);
    return wrapper;
}

function interfaceNode(control, index, previous, records, drafts) {
    switch (control.type) {
        case "text": {
            const card = make("section", "card info");
            if (control.label) card.append(make("h2", "group-label", control.label));
            card.append(make("p", "", control.text));
            return card;
        }
        case "private": {
            const card = make("section", "private-card");
            if (control.tone) card.dataset.tone = control.tone;
            const label = make("h2", "private-label");
            const lock = make("span", "lock");
            lock.setAttribute("aria-hidden", "true");
            label.append(lock, document.createTextNode(control.label || "Private"));
            card.append(label, deckhousePrivate(card, control) || make("p", "private-content", control.text));
            if (control.description) card.append(make("p", "private-description", control.description));
            return card;
        }
        case "button": {
            const controlButton = button(control.label, control.tone, () => action(control.action, control.value));
            controlButton.disabled = Boolean(control.disabled);
            controlButton.dataset.focusKey = JSON.stringify(["button", control.action, control.value]);
            if (deckhousePresentation()) {
                const match = /^r\d+t\d+_(browser|draw|last|last_confirm|dead)$/u.exec(control.action);
                if (match) controlButton.dataset.deckhouseControl = match[1];
            }
            return controlButton;
        }
        case "grid":
        case "vote":
            return grid(control, index);
        case "input":
            return textEntry(control, index, drafts);
        case "confirm":
            return confirmation(control);
        case "timer":
            return timerNode(control, index, previous, records);
        case "status":
            return statusNode(control);
        default:
            return null;
    }
}

function gameScreen(view, nextRevision) {
    if (!player || !view || typeof view.title !== "string" || !Number.isSafeInteger(nextRevision)) return;
    if (revision != null && nextRevision < revision) return;
    revision = nextRevision;
    entry = null;
    applyPresentation(view.game || serverTitle);

    const elements = Array.isArray(view.elements) ? view.elements : [];
    const scene = JSON.stringify([view.title, view.eyebrow]);
    const key = JSON.stringify([
        view.title, view.eyebrow, view.game, view.text, view.theme, view.status, view.timer?.label, Boolean(view.timer),
        elements.map((element) => element.type === "timer" ? { type: "timer", label: element.label } : element),
        view.pocket?.pad
    ]);
    if (renderedView?.key === key) {
        updateTimers(view, elements, timerRecords);
        refreshTimers();
        return;
    }

    const sameScene = renderedView?.scene === scene;
    const lastScene = renderedView?.scene;
    const focused = document.activeElement;
    const focusedControl = screen.contains(focused) ? focused.dataset.focusKey : null;
    const drafts = new Map();
    const handScroll = new Map();
    if (sameScene) {
        for (const input of screen.querySelectorAll("input[data-focus-key]")) drafts.set(input.dataset.focusKey, input.value);
        if (deckhousePresentation()) {
            for (const row of screen.querySelectorAll("[data-deckhouse-scroll]")) {
                handScroll.set(row.dataset.deckhouseScroll, row.scrollLeft);
            }
        }
    }

    applyTheme(view.theme);
    const heading = hero(view.title, view.eyebrow || view.game || serverTitle, view.text);
    if (!sameScene && printedClub()) heading.classList.add("new-docket");
    const previous = new Map(sameScene ? timerRecords.map((timer) => [timer.key, timer]) : []);
    const records = [];
    const body = make("div", "interface");
    releasePad?.();
    releasePad = undefined;
    const pad = gamePad(view.pocket?.pad);
    if (pad) body.append(pad);
    for (const [index, control] of elements.entries()) {
        const node = interfaceNode(control, index, previous, records, drafts);
        if (node) {
            if (pad && index < 2) node.classList.add("play-pad-fallback");
            body.append(node);
        }
    }
    const content = [heading];
    if (view.timer) content.push(timerNode(view.timer, "main", previous, records));
    if (view.status) content.push(statusNode(view.status));
    content.push(notice());
    if (body.childElementCount) content.push(body);
    content.push(identity());
    screen.replaceChildren(...content);
    renderedView = { key, scene };
    if (handScroll.size) {
        for (const row of screen.querySelectorAll("[data-deckhouse-scroll]")) {
            row.scrollLeft = handScroll.get(row.dataset.deckhouseScroll) ?? 0;
        }
    }

    updateTimers(view, elements, records);
    setTimers(records);
    if (lastScene && !sameScene) window.scrollTo(0, 0);
    if (focusedControl) {
        const replacement = Array.from(screen.querySelectorAll("[data-focus-key]")).find((control) =>
            control.dataset.focusKey === focusedControl && !control.disabled);
        if (replacement) {
            replacement.focus({ preventScroll: true });
            if (focused instanceof HTMLInputElement && replacement instanceof HTMLInputElement && sameScene) {
                replacement.setSelectionRange(focused.selectionStart, focused.selectionEnd);
            }
        } else {
            heading.querySelector("h1").focus({ preventScroll: true });
        }
    }
}

function setServerInfo(frame) {
    if (typeof frame.title === "string" && frame.title) {
        serverTitle = frame.title;
        document.title = serverTitle + " · VXL Companion";
        applyPresentation(serverTitle);
        themeMeta.content = presentationBackground();
    }
    if (typeof frame.admission === "boolean") admission = frame.admission;
    if (typeof frame.pocket === "boolean") pocketAvailable = frame.pocket;
    if (!credential && !player) {
        linkLabel(admission === false ? "Room locked" : "Host reachable", admission === false ? "warning" : "success");
        entryScreen();
    }
}

function incoming(event, transport) {
    if (socket !== transport || typeof event.data !== "string" || event.data.length > 65536) return;
    let frame;
    try {
        frame = JSON.parse(event.data);
    } catch {
        return;
    }
    switch (frame?.type) {
        case "hello":
            setServerInfo(frame);
            break;
        case "welcome":
            if (typeof frame.token !== "string" || typeof frame.player?.name !== "string") return;
            player = frame.player;
            joinName = player.name;
            remember(frame.token);
            pending = "";
            reconnectAttempt = 0;
            setServerInfo(frame);
            linkLabel("In the room", "success");
            setNotice("");
            seatScreen();
            break;
        case "view":
            gameScreen(frame.view, frame.revision);
            break;
        case "error": {
            const resumeFailed = pending === "resume";
            pending = "";
            if (resumeFailed) {
                if (frame.code === "expired") {
                    forget();
                    linkLabel(admission === false ? "Room locked" : "Host reachable", admission === false ? "warning" : "success");
                    entryScreen();
                } else {
                    transport.close();
                }
            }
            updateEntry();
            setNotice(typeof frame.message === "string" ? frame.message : "The host could not complete that action.");
            break;
        }
        case "closed": {
            const leaving = pending === "leave";
            pending = "";
            forget();
            player = null;
            setNotice("");
            terminal = !leaving;
            if (leaving) {
                entryScreen();
                setNotice("You left the room.");
            } else {
                linkLabel("Session closed", "warning");
                recoveryScreen();
                if (typeof frame.message === "string") setNotice(frame.message);
            }
            transport.close();
            break;
        }
        default:
            break;
    }
}

function retryLater() {
    if (terminal || pageHidden || reconnect) return;
    const wait = Math.min(8000, 420 * 2 ** Math.min(reconnectAttempt++, 5));
    reconnect = window.setTimeout(dial, wait + Math.random() * 200);
}

function dial() {
    if (reconnect) window.clearTimeout(reconnect);
    reconnect = null;
    if (pageHidden || terminal || (socket && socket.readyState < WebSocket.CLOSING)) return;
    linkLabel(credential ? "Reconnecting" : "Connecting", "warning");
    if (credential) recoveryScreen();
    else entryScreen();

    const scheme = location.protocol === "https:" ? "wss:" : "ws:";
    let transport;
    try {
        transport = new WebSocket(scheme + "//" + location.host + "/session");
    } catch {
        linkLabel("Host unreachable", "danger");
        retryLater();
        return;
    }
    socket = transport;
    transport.addEventListener("open", () => {
        if (socket !== transport) return;
        if (credential) {
            pending = "resume";
            transmit({ type: "resume", token: credential.token });
        } else {
            linkLabel("Host reachable", "success");
            entryScreen();
        }
    });
    transport.addEventListener("message", (event) => incoming(event, transport));
    transport.addEventListener("close", () => {
        if (socket !== transport) return;
        socket = null;
        const leaving = pending === "leave";
        admission = null;
        pending = "";
        player = null;
        if (pageHidden || terminal) return;
        if (credential) {
            linkLabel("Reconnecting", "warning");
            recoveryScreen();
        } else {
            linkLabel("Host unreachable", "danger");
            entryScreen();
            if (leaving) setNotice("You left the room.");
            else if (!noticeText) {
                setNotice("Check that the host is running and you’re on the same local network.");
            }
        }
        retryLater();
    });
}

window.addEventListener("online", () => {
    if (!terminal) dial();
});
window.addEventListener("offline", () => {
    if (socket && socket.readyState < WebSocket.CLOSING) socket.close();
});
window.addEventListener("hashchange", () => {
    const nextCode = normalCode(window.location.hash.slice(1));
    if (nextCode && nextCode !== roomCode) window.location.reload();
});
document.addEventListener("visibilitychange", () => {
    if (document.hidden) releasePad?.();
});
window.addEventListener("pagehide", () => {
    releasePad?.();
    pageHidden = true;
    if (reconnect) window.clearTimeout(reconnect);
    reconnect = null;
    pending = "";
    player = null;
    if (credential) {
        linkLabel("Reconnecting", "warning");
        recoveryScreen();
    }
    if (socket) socket.close();
});
window.addEventListener("pageshow", (event) => {
    if (!event.persisted) return;
    pageHidden = false;
    dial();
});

dial();
