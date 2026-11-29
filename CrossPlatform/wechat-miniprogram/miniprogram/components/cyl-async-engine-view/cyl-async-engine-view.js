/**
 * The only animation component this example still owns: the stand-in for CYLTabBarController's PAG and SVGA engines, which
 * live in the "engines" subpackage to keep the main package under 2 MB. A page cannot bind an async subpackage component
 * to an abstract node directly (WeChat falls back to the placeholder), so the pages give this component to
 * `generic:cyl-pag-view` and `generic:cyl-svga-view`; it uses the engine in the subpackage, behind a componentPlaceholder.
 * Lottie and Rive are bound directly (generic:cyl-lottie-view="cyl-lottie", generic:cyl-rive-view="cyl-rive").
 *
 * The file arrives as a loadable `path` (cyl-tag-list resolves it, utils/tag-animations.js registers the files); this
 * component only picks PAG or SVGA by its extension, rests on the resting frame once the file is drawn, plays a request
 * that came while it was loading, and forwards the engine's methods. Members: the engine contract of
 * cyl-animated-item (its default, cyl-animation-placeholder, has the same ones).
 *
 * TODO (CYLTabBarController): when the engines can be bound from an async subpackage, or ship a component for it,
 * delete this component (docs/animated-item-migration.md).
 */
/**
 * An engine component's method as a bound function: `cyl<Name>` (the engine contract of cyl-animated-item since
 * CYLTabBarController 370d5eb5), else `cyl_<legacy>` (the engine packages of the same commit still spell it that way).
 */
function engineMethod(player, name, legacy) {
  const method = player[`cyl${name}`] || player[`cyl_${legacy}`];
  return typeof method === 'function' ? method.bind(player) : null;
}

Component({
  properties: {
    path: { type: String, value: '', observer: 'reload' },
    loop: { type: Boolean, value: false },
    speed: { type: Number, value: 1 },
    autoplay: { type: Boolean, value: true },
    restingFrame: { type: String, value: 'first', observer: 'rest' },
    wasmPath: { type: String, value: '' },
    colors: { type: Object, value: null },
    label: { type: String, value: '' },
  },

  /** `filePath`: the file without the "#" options, which cyl-pag and cyl-svga would read as part of its name. */
  data: { engine: '', filePath: '' },

  lifetimes: {
    ready() {
      this.isReady = true;
      this.load();
    },
    detached() {
      this.isReady = false;
    },
  },

  methods: {
    reload() {
      if (this.isReady) this.load();
    },

    load() {
      const file = String(this.data.path || '').split('#')[0];
      const engine = /\.svga(\.bin)?$/i.test(file) ? 'svga' : (/\.pag(\.bin)?$/i.test(file) ? 'pag' : '');
      this.loaded = false;
      this.setData({ engine, filePath: engine ? file : '' });
      if (!engine) this.triggerEvent('error', { message: `cyl-async-engine-view: not a PAG or SVGA file '${this.data.path}'` });
    },

    onEngineError(event) {
      this.triggerEvent('error', { message: (event && event.detail && event.detail.message) || 'cyl-async-engine-view: the engine failed' });
    },

    /** The engine drew the file: the resting frame, then autoplay (or a play asked for while loading). */
    onEngineReady() {
      this.loaded = true;
      this.rest();
      this.triggerEvent('ready', {});
      if (this.data.autoplay || this.pendingPlay) this.cylPlayFromStart();
    },

    player() {
      return this.data.engine ? this.selectComponent('#engine') : null;
    },

    /** The resting frame: the last while selected ('last'), else the tag's restingProgress after "#" (0 by default). */
    rest() {
      if (!this.loaded) return;
      const player = this.player();
      const setProgress = player && engineMethod(player, 'SetProgress', 'setProgress');
      if (!setProgress) return;
      const hash = String(this.data.path || '').split('#')[1] || '';
      const match = /(?:^|&)restingProgress=([0-9.]+)/.exec(hash);
      const resting = match ? Number(match[1]) || 0 : 0;
      setProgress(this.data.restingFrame === 'last' ? 1 : Math.min(1, Math.max(0, resting)));
    },

    /** Plays from progress 0 (Play all, or a tapped tag); with `loop`, until it is turned off. */
    cylPlayFromStart() {
      if (!this.loaded) {
        this.pendingPlay = true;
        return;
      }
      this.pendingPlay = false;
      const player = this.player();
      const play = player && engineMethod(player, 'PlayFromStart', 'playFromStart');
      if (play) play();
    },

    cylPlay() {
      this.cylPlayFromStart();
    },

    cylPause() {
      this.forward('Pause', 'pause');
    },

    cylStop() {
      this.pendingPlay = false;
      this.rest();
    },

    cylGoToAndStop(...args) {
      this.forward('GoToAndStop', 'goToAndStop', args);
    },

    cylGoToAndPlay(...args) {
      this.forward('GoToAndPlay', 'goToAndPlay', args);
    },

    cylSetProgress(...args) {
      this.forward('SetProgress', 'setProgress', args);
    },

    cylSetSpeed(...args) {
      this.forward('SetSpeed', 'setSpeed', args);
    },

    cylLottieAnimation() {
      const player = this.player();
      const animation = player && engineMethod(player, 'LottieAnimation', 'animation');
      return animation ? animation() : null;
    },

    forward(method, legacy, args = []) {
      const player = this.loaded ? this.player() : null;
      const call = player && engineMethod(player, method, legacy);
      if (call) call(...args);
    },
  },
});
