function referenceArt(template) {
    if (!template?.nodes || !template.w || !template.h) return null;
    const namespace = "http://www.w3.org/2000/svg";
    const image = document.createElementNS(namespace, "svg");
    image.setAttribute("viewBox", `0 0 ${template.w} ${template.h}`);
    image.setAttribute("class", "paper-reference");
    image.setAttribute("role", "img");
    image.setAttribute("aria-label", "Your private drawing reference");
    const number = (value, fallback = 0) => Number.isFinite(value) ? value : fallback;
    function append(parent, source) {
        const {x = 0, y = 0, w = 0, h = 0, type} = source;
        const tag = {rect: "rect", oval: "ellipse", text: "text", path: "path", group: "g"}[type];
        if (!tag) return;
        const node = document.createElementNS(namespace, tag);
        function attrs(fields) {
            for (const [key, value] of Object.entries(fields)) node.setAttribute(key, value);
        }
        if (type === "rect") attrs({x, y, width: w, height: h, rx: number(source.radius)});
        if (type === "oval") attrs({cx: x + w / 2, cy: y + h / 2, rx: w / 2, ry: h / 2});
        if (type === "path") {
            const points = (source.points || []).filter(p => Array.isArray(p) && p.length === 2 && p.every(Number.isFinite));
            const outline = points.length ? "M" + points.map(p => p.join(" ")).join(" L") + (source.closed ? " Z" : "") : "";
            attrs({d: typeof source.d === "string" ? source.d : outline});
        }
        if (type === "text") {
            attrs({x, y, "font-size": number(source.size, 16),
                "font-weight": source.bold ? 700 : 400,
                "text-anchor": {center: "middle", right: "end"}[source.align] || "start"});
            node.textContent = source.text;
        }
        if (type === "group") {
            attrs({transform: `translate(${x} ${y}) rotate(${number(source.rotate)}) scale(${number(source.scale, 1)})`});
            for (const child of source.nodes || []) append(node, child);
        } else {
            attrs({fill: validColor.test(source.fill) ? source.fill : "none",
                stroke: validColor.test(source.stroke) ? source.stroke : "none",
                "stroke-width": number(source.line, 1), "stroke-linejoin": "round", "stroke-linecap": "round"});
        }
        parent.append(node);
    }
    for (const node of template.nodes) append(image, node);
    return image;
}

class BrowserInk {
    constructor(info) {
        this.info = info;
        this.paper = make("section", "card browser-ink");
        this.canvas = make("canvas", "ink-board");
        this.canvas.width = info.width;
        this.canvas.height = info.height;
        this.canvas.setAttribute("aria-label", info.title || "Drawing canvas");
        this.context = this.canvas.getContext("2d");
        this.context.lineCap = "round";
        this.context.lineJoin = "round";
        this.color = 1;
        this.width = Math.max(3, Math.round(info.width / 50));
        this.pointer = null;
        this.stroke = null;
        this.sequence = 0;
        this.queue = [];
        this.flight = null;
        this.syncing = false;
        this.firstView = true;
        this.sealed = Boolean(info.sealed);
        this.offline = false;
        this.submitting = false;
        const tools = make("div", "ink-palette");
        this.palette = [info.paper, ...info.palette];
        this.paints = this.palette.map((color, i) => {
            const name = i === 0 ? "Eraser" : info.inkNames?.[i - 1] || `Ink ${i}`;
            const paint = button(name, null, () => this.select(i));
            paint.style.setProperty("--swatch", color);
            paint.title = name;
            paint.setAttribute("aria-label", name);
            tools.append(paint);
            return paint;
        });
        this.select(1);
        this.clear = button("Clear drawing", "secondary", () => {
            if (!this.active() || this.pointer != null) return;
            this.record([7]);
        });
        this.submit = button("Lock drawing", "accent", () => {
            if (!this.active()) return;
            this.endPointer();
            this.submitting = true;
            this.record([8]);
            this.status();
        });
        const actions = make("div", "ink-actions");
        actions.append(this.clear, this.submit);
        this.message = make("p", "footnote");
        this.message.setAttribute("aria-live", "polite");
        this.paper.append(this.canvas, tools, actions, this.message);
        this.canvas.addEventListener("pointerdown", event => this.begin(event));
        this.canvas.addEventListener("pointermove", event => this.extend(event));
        for (const kind of ["pointerup", "pointercancel", "lostpointercapture"]) {
            this.canvas.addEventListener(kind, event => {
                if (this.pointer === event.pointerId) this.endPointer();
            });
        }
        this.blank();
        this.status();
    }

    select(i) {
        this.color = i;
        this.paints.forEach((paint, index) => paint.setAttribute("aria-pressed", index === i));
    }

    active() {
        return !this.sealed && !this.offline && !this.syncing && !this.submitting;
    }

    status() {
        this.clear.disabled = !this.active();
        this.submit.disabled = !this.active();
        this.message.textContent = this.sealed ? "Drawing locked."
            : this.offline ? "Reconnecting to the studio…"
            : this.syncing ? "Recovering your drawing…"
            : this.submitting ? "Locking your drawing…" : "Draw with a finger or pointer.";
    }

    xy(event) {
        const bounds = this.canvas.getBoundingClientRect();
        const clamp = (x, max) => Math.min(max - 1, Math.max(0, Math.floor(x)));
        return [clamp((event.clientX - bounds.left) * this.canvas.width / bounds.width, this.canvas.width),
            clamp((event.clientY - bounds.top) * this.canvas.height / bounds.height, this.canvas.height)];
    }

    begin(event) {
        if (!this.active() || this.pointer != null || event.button !== 0) return;
        event.preventDefault();
        this.pointer = event.pointerId;
        this.canvas.setPointerCapture(this.pointer);
        this.record([0, ...this.xy(event), this.width, this.color]);
    }

    extend(event) {
        if (this.pointer !== event.pointerId || !this.active()) return;
        const [x, y] = this.xy(event);
        if (this.stroke && (this.stroke.x !== x || this.stroke.y !== y)) this.record([1, x, y]);
    }

    endPointer() {
        if (this.pointer == null) return;
        this.pointer = null;
        this.record([2]);
    }

    blank() {
        this.stroke = null;
        this.context.fillStyle = this.info.paper;
        this.context.fillRect(0, 0, this.canvas.width, this.canvas.height);
    }

    apply(op) {
        const [verb, x, y, width, color] = op;
        const ctx = this.context;
        if (verb === 7) this.blank();
        if (verb === 0) {
            this.stroke = {x, y, width, color};
            ctx.beginPath();
            ctx.fillStyle = this.palette[color];
            ctx.arc(x + 0.5, y + 0.5, width / 2, 0, 2 * Math.PI);
            ctx.fill();
        } else if (verb === 1 && this.stroke) {
            ctx.beginPath();
            ctx.strokeStyle = this.palette[this.stroke.color];
            ctx.lineWidth = this.stroke.width;
            ctx.moveTo(this.stroke.x + 0.5, this.stroke.y + 0.5);
            ctx.lineTo(x + 0.5, y + 0.5);
            ctx.stroke();
            this.stroke.x = x;
            this.stroke.y = y;
        } else if (verb === 2) {
            this.stroke = null;
        }
    }

    record(op) {
        this.apply(op);
        this.queue.push(op);
        this.schedule();
    }

    schedule() {
        if (this.timer || this.offline || this.syncing || !this.queue.length) return;
        this.timer = setTimeout(() => {
            this.timer = null;
            this.sendBatch();
        }, 34);
    }

    sendBatch() {
        if (this.flight || this.offline || this.syncing || !this.queue.length) return;
        let length = 0;
        let clears = 0;
        while (length < Math.min(24, this.queue.length)) {
            if (this.queue[length][0] === 7 && ++clears > 4) break;
            length += 1;
            if (this.queue[length - 1][0] === 8) break;
        }
        const ops = this.queue.slice(0, length);
        const seq = this.sequence + 1;
        if (!transmit({type: "ink", surface: this.info.id, seq, ops})) return;
        this.queue.splice(0, length);
        this.flight = {seq, ops};
        this.retry = setTimeout(() => {
            if (this.flight?.seq === seq && !this.offline) {
                this.queue.unshift(...this.flight.ops);
                this.flight = null;
                this.sendBatch();
            }
        }, 1000);
    }

    reply(frame) {
        if (frame.surface !== this.info.id) return;
        if (frame.type === "ink_ack") {
            if (!this.flight || frame.seq !== this.flight.seq) return;
            clearTimeout(this.retry);
            this.sequence = frame.seq;
            this.flight = null;
            this.schedule();
        } else if (frame.type === "ink_sync" && this.syncing) {
            for (const op of frame.ops || []) this.apply(op);
            this.sequence = frame.seq;
            if (frame.done) {
                if (this.flight) {
                    if (this.flight.seq > this.sequence) this.queue.unshift(...this.flight.ops);
                    this.flight = null;
                }
                this.syncing = false;
                if (this.sealed) this.queue.length = 0;
                for (const op of this.queue) this.apply(op);
                this.status();
                this.schedule();
            } else {
                transmit({type: "ink_sync", surface: this.info.id, seq: this.sequence});
            }
        }
    }

    connectionLost() {
        this.endPointer();
        this.offline = true;
        clearTimeout(this.retry);
        this.status();
    }

    view(info) {
        this.sealed = Boolean(info.sealed);
        if (this.firstView || this.offline) {
            this.firstView = false;
            this.offline = false;
            this.syncing = true;
            this.blank();
            transmit({type: "ink_sync", surface: info.id, seq: 0});
        }
        this.status();
    }
}

let browserInk;
let referenceNode;
let referenceKey;
const drawCompanionView = gameScreen;
gameScreen = function (view, nextRevision) {
    if (!player || !view || nextRevision < revision) return;
    drawCompanionView(view, nextRevision);
    const ink = view.pocket?.ink;
    if (ink?.id && Array.isArray(ink.palette)) {
        if (browserInk?.info.id !== ink.id) {
            browserInk?.connectionLost();
            browserInk?.paper.remove();
            browserInk = new BrowserInk(ink);
        }
        browserInk.view(ink);
        if (!screen.contains(browserInk.paper)) screen.querySelector("[data-notice]")?.after(browserInk.paper);
    } else if (browserInk) {
        browserInk.connectionLost();
        browserInk.paper.remove();
        browserInk = null;
    }
    const template = view.pocket?.templates?.["drawing-reference"];
    const key = template ? JSON.stringify(template) : null;
    if (key !== referenceKey) {
        referenceNode?.remove();
        referenceNode = referenceArt(template);
        referenceKey = key;
    }
    if (referenceNode && !screen.contains(referenceNode)) screen.querySelector("[data-notice]")?.after(referenceNode);
};

const receiveCompanionMessage = incoming;
incoming = function (event, transport) {
    if (browserInk && socket === transport && typeof event.data === "string" && event.data.length <= 65536) {
        let frame;
        try {
            frame = JSON.parse(event.data);
        } catch {
            return;
        }
        if (frame?.type === "ink_ack" || frame?.type === "ink_sync") {
            browserInk.reply(frame);
            return;
        }
    }
    receiveCompanionMessage(event, transport);
};

function watchInkConnection(transport) {
    transport?.addEventListener("close", () => browserInk?.connectionLost(), {once: true});
}

watchInkConnection(socket);
const connectCompanion = dial;
dial = function () {
    const previous = socket;
    connectCompanion();
    if (socket !== previous) watchInkConnection(socket);
};

