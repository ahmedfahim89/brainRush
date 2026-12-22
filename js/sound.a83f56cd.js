// Mokh Rush game sounds (US-70): short tones made in the browser with Web Audio, so there are no audio
// files to load. game.js decides what to play and when; this file makes the sound and keeps the mute
// choice on this device.
//   window.BrainRushSound = { play(name), isOn(), setOn(on), DRUMROLL_MS }
// Loaded before game.js. Pages without it (the Integration Quiz) are silent.
'use strict';

(function () {
  const MUTED_KEY = 'brainrush.muted';
  const LATE_MS = 300;       // a sound the browser held back longer than this is dropped, not played late
  const DRUMROLL_MS = 1600;
  const Ctx = window.AudioContext || window.webkitAudioContext;

  /** Quick low thumps that get louder. */
  function drumroll() {
    const step = 0.05;
    const hits = Math.floor(DRUMROLL_MS / 1000 / step);
    return Array.from({ length: hits }, (_, i) => ['triangle', 150, 70, i * step, 0.07, 0.12 + 0.25 * (i / hits)]);
  }

  // Each note: [wave, start Hz, end Hz, starts at (s), lasts (s), volume]
  const SOUNDS = {
    tick: [['sine', 1000, 1000, 0, 0.06, 0.12]],
    correct: [['triangle', 660, 660, 0, 0.12, 0.2], ['triangle', 990, 990, 0.1, 0.25, 0.2]],
    wrong: [['sawtooth', 220, 110, 0, 0.4, 0.1]],
    beep: [['square', 440, 440, 0, 0.18, 0.15]], // Beat the Clock 3, 2, 1
    go: [['square', 880, 880, 0, 0.6, 0.15]],
    drumroll: drumroll(),
    fanfare: [
      ['triangle', 523, 523, 0, 0.14, 0.2], ['triangle', 659, 659, 0.13, 0.14, 0.2], ['triangle', 784, 784, 0.26, 0.14, 0.2],
      ['triangle', 1047, 1047, 0.4, 0.7, 0.2], ['triangle', 659, 659, 0.4, 0.7, 0.12], ['triangle', 784, 784, 0.4, 0.7, 0.12],
    ],
  };

  let ctx = null; // one AudioContext for the page
  let on = loadOn();

  function loadOn() {
    try {
      return window.localStorage.getItem(MUTED_KEY) !== '1';
    } catch (err) {
      return true; // storage disabled
    }
  }

  /** The running audio context, as a promise; browsers hold it back until the first tap on the page. */
  function ready() {
    if (!ctx) ctx = new Ctx();
    return ctx.state === 'running' ? Promise.resolve() : ctx.resume();
  }

  function playNote(note, base) {
    const [wave, hz, endHz, at, seconds, volume] = note;
    const start = base + at;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = wave;
    osc.frequency.setValueAtTime(hz, start);
    osc.frequency.linearRampToValueAtTime(endHz, start + seconds);
    gain.gain.setValueAtTime(0, start);
    gain.gain.linearRampToValueAtTime(volume, start + 0.01); // no click at the start
    gain.gain.setValueAtTime(volume, start + seconds * 0.6);
    gain.gain.linearRampToValueAtTime(0, start + seconds);   // nor at the end
    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.start(start);
    osc.stop(start + seconds + 0.02);
  }

  /** Play a sound by name. False when sounds are off or the browser has no Web Audio. */
  function play(name) {
    if (!on || !Ctx) return false;
    const asked = Date.now();
    try {
      ready().then(() => {
        if (on && Date.now() - asked < LATE_MS) SOUNDS[name].forEach((note) => playNote(note, ctx.currentTime));
      }).catch(() => {}); // no sound is fine: everything also shows on screen
    } catch (err) {
      return false;
    }
    return true;
  }

  function setOn(value) {
    on = value;
    if (!on && ctx) { // cut what is playing now
      ctx.close().catch(() => {});
      ctx = null;
    }
    try {
      if (on) window.localStorage.removeItem(MUTED_KEY);
      else window.localStorage.setItem(MUTED_KEY, '1');
    } catch (err) {
      // storage full or disabled: the choice lasts until the page is closed
    }
  }

  // iPhones only unlock audio inside a tap, and the timer's ticks are not one (e.g. after a refresh).
  if (Ctx) {
    document.addEventListener('click', () => {
      if (!on) return;
      try {
        ready().catch(() => {});
      } catch (err) {
        // no audio on this device
      }
    }, true);
  }

  window.BrainRushSound = { play: play, isOn: () => on, setOn: setOn, DRUMROLL_MS: DRUMROLL_MS };
})();
