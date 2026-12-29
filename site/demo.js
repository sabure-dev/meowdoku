// Instant zero-dependency playable 5×5 Meowdoku web demo!
// Uses 3 real unique logical levels straight from assets/levels/campaign.json.
(function () {
  const DEMO_LEVELS = [
    {
      id: 1,
      size: 5,
      title: "Уровень 1 из 3",
      regions: [
        [1, 1, 1, 1, 0],
        [1, 1, 1, 3, 0],
        [2, 1, 1, 3, 3],
        [2, 2, 1, 4, 3],
        [2, 2, 4, 4, 3],
      ],
      solution: [4, 1, 3, 0, 2],
    },
    {
      id: 3,
      size: 5,
      title: "Уровень 2 из 3",
      regions: [
        [1, 1, 1, 1, 1],
        [1, 4, 2, 1, 1],
        [4, 4, 2, 2, 0],
        [4, 4, 2, 0, 0],
        [4, 3, 3, 0, 0],
      ],
      solution: [4, 2, 0, 3, 1],
    },
    {
      id: 6,
      size: 5,
      title: "Уровень 3 из 3",
      regions: [
        [0, 2, 2, 2, 2],
        [0, 1, 2, 2, 2],
        [1, 1, 3, 3, 4],
        [1, 3, 3, 4, 4],
        [1, 3, 3, 3, 4],
      ],
      solution: [0, 3, 1, 4, 2],
    },
  ];

  const CAT_ASSETS = [
    "assets/cat_tuxedo.png",
    "assets/cat_apricot.png",
    "assets/cat_calico.png",
    "assets/cat_british.png",
  ];

  const boardEl = document.getElementById("demo-board");
  if (!boardEl) return;

  const titleEl = document.getElementById("demo-level-title");
  const livesEl = document.getElementById("demo-lives");
  const statusEl = document.getElementById("demo-status");
  const countEl = document.getElementById("demo-cats-count");
  const modeCrossBtn = document.getElementById("demo-mode-cross");
  const modeCatBtn = document.getElementById("demo-mode-cat");
  const undoBtn = document.getElementById("demo-undo");
  const hintBtn = document.getElementById("demo-hint");
  const resetBtn = document.getElementById("demo-reset");
  const nextBtn = document.getElementById("demo-next");
  const winBanner = document.getElementById("demo-win-banner");
  const winTitle = document.getElementById("demo-win-title");

  let levelIdx = 0;
  let toolMode = "cross"; // 'cross' | 'cat'
  let lives = 3;
  let pets = new Map(); // "r,c" -> catAsset
  let manualCross = new Set();
  let wrongCross = new Set();
  let autoCross = new Set();
  let history = [];
  let lastCatIdx = -1;
  let lastTap = { key: null, ts: 0 };
  let hintKey = null;
  let gameOver = false;
  let won = false;
  let swiping = false;
  let swipeAdd = true;

  const keyOf = (r, c) => `${r},${c}`;
  const cur = () => DEMO_LEVELS[levelIdx];

  function nextCatAsset() {
    let idx;
    do {
      idx = Math.floor(Math.random() * CAT_ASSETS.length);
    } while (idx === lastCatIdx && CAT_ASSETS.length > 1);
    lastCatIdx = idx;
    return CAT_ASSETS[idx];
  }

  function recomputeAutoCross() {
    autoCross.clear();
    const lv = cur();
    const n = lv.size;
    for (const k of pets.keys()) {
      const [pr, pc] = k.split(",").map(Number);
      const reg = lv.regions[pr][pc];
      for (let r = 0; r < n; r++) {
        for (let c = 0; c < n; c++) {
          const kk = keyOf(r, c);
          if (pets.has(kk)) continue;
          const sameRow = r === pr;
          const sameCol = c === pc;
          const sameReg = lv.regions[r][c] === reg;
          const touch = Math.abs(r - pr) <= 1 && Math.abs(c - pc) <= 1;
          if (sameRow || sameCol || sameReg || touch) {
            autoCross.add(kk);
          }
        }
      }
    }
  }

  function pushUndo() {
    history.push({
      manual: new Set(manualCross),
      pets: new Map(pets),
      wrong: new Set(wrongCross),
    });
    if (history.length > 40) history.shift();
  }

  function loadLevel(idx) {
    levelIdx = (idx + DEMO_LEVELS.length) % DEMO_LEVELS.length;
    lives = 3;
    pets.clear();
    manualCross.clear();
    wrongCross.clear();
    autoCross.clear();
    history = [];
    hintKey = null;
    gameOver = false;
    won = false;
    winBanner.hidden = true;
    statusEl.textContent = "Тап = × · двойной тап = котик · свайп рисует ×";
    render();
  }

  function placeCat(r, c) {
    if (won || gameOver) return;
    const k = keyOf(r, c);
    if (pets.has(k) || wrongCross.has(k)) return;
    const lv = cur();
    if (lv.solution[r] === c) {
      pushUndo();
      manualCross.delete(k);
      pets.set(k, nextCatAsset());
      hintKey = null;
      recomputeAutoCross();
      statusEl.textContent = `Отлично! Найдено ${pets.size} из ${lv.size}`;
      if (pets.size === lv.size) {
        won = true;
        winTitle.textContent =
          levelIdx + 1 < DEMO_LEVELS.length
            ? "Уровень пройден!"
            : "Все 3 демо-уровня пройдены!";
        nextBtn.textContent =
          levelIdx + 1 < DEMO_LEVELS.length
            ? "Следующий уровень →"
            : "Сыграть ещё раз";
        winBanner.hidden = false;
        burstConfetti();
      }
    } else {
      pushUndo();
      manualCross.delete(k);
      wrongCross.add(k);
      lives = Math.max(0, lives - 1);
      statusEl.textContent =
        lives > 0 ? "Ой, там не котик! −1 рыбка" : "Рыбки закончились! Попробуй ещё раз";
      if (lives === 0) gameOver = true;
      render(k);
      return;
    }
    render();
  }

  function toggleCross(r, c) {
    if (won || gameOver) return;
    const k = keyOf(r, c);
    if (pets.has(k) || wrongCross.has(k)) return;
    pushUndo();
    if (manualCross.has(k)) manualCross.delete(k);
    else manualCross.add(k);
    hintKey = null;
    render();
  }

  function giveHint() {
    if (won || gameOver) return;
    const lv = cur();
    for (let r = 0; r < lv.size; r++) {
      const c = lv.solution[r];
      const k = keyOf(r, c);
      if (!pets.has(k)) {
        hintKey = k;
        statusEl.textContent = `Подсказка: загляни в строку ${r + 1}, столбец ${c + 1}!`;
        render();
        return;
      }
    }
  }

  function burstConfetti() {
    const colors = ["#f29b50", "#f5a5bc", "#7ec495", "#9bbef0", "#ffd86b"];
    for (let i = 0; i < 24; i++) {
      const dot = document.createElement("span");
      dot.className = "demo-confetti";
      dot.style.left = `${15 + Math.random() * 70}%`;
      dot.style.background = colors[i % colors.length];
      dot.style.animationDelay = `${Math.random() * 0.25}s`;
      boardEl.appendChild(dot);
      setTimeout(() => dot.remove(), 1100);
    }
  }

  function setMode(mode) {
    toolMode = mode;
    modeCrossBtn.classList.toggle("active", mode === "cross");
    modeCatBtn.classList.toggle("active", mode === "cat");
  }

  function render(shakeKey) {
    const lv = cur();
    titleEl.textContent = lv.title;
    livesEl.textContent = "🐟".repeat(lives) + "○".repeat(3 - lives);
    countEl.textContent = `${pets.size}/${lv.size}`;
    undoBtn.disabled = history.length === 0 || won;

    boardEl.style.gridTemplateColumns = `repeat(${lv.size}, 1fr)`;
    boardEl.innerHTML = "";

    for (let r = 0; r < lv.size; r++) {
      for (let c = 0; c < lv.size; c++) {
        const k = keyOf(r, c);
        const reg = lv.regions[r][c];
        const cell = document.createElement("button");
        cell.type = "button";
        cell.className = `demo-cell r${reg}`;
        cell.dataset.r = r;
        cell.dataset.c = c;
        cell.setAttribute("aria-label", `Клетка ${r + 1},${c + 1}`);

        if (k === hintKey) cell.classList.add("is-hint");
        if (k === shakeKey) cell.classList.add("is-error");

        if (pets.has(k)) {
          cell.classList.add("has-cat");
          const img = document.createElement("img");
          img.src = pets.get(k);
          img.alt = "Котик";
          img.draggable = false;
          cell.appendChild(img);
        } else if (wrongCross.has(k)) {
          cell.classList.add("is-wrong");
          cell.textContent = "×";
        } else if (manualCross.has(k) || autoCross.has(k)) {
          cell.classList.add(autoCross.has(k) ? "is-auto-x" : "is-x");
          cell.textContent = "×";
        }

        cell.addEventListener("contextmenu", (e) => {
          e.preventDefault();
          placeCat(r, c);
        });

        cell.addEventListener("pointerdown", (e) => {
          if (e.button === 2) return;
          const now = Date.now();
          if (toolMode === "cat") {
            placeCat(r, c);
            return;
          }
          if (lastTap.key === k && now - lastTap.ts < 340) {
            lastTap = { key: null, ts: 0 };
            placeCat(r, c);
            return;
          }
          lastTap = { key: k, ts: now };
          swiping = true;
          swipeAdd = !manualCross.has(k);
          toggleCross(r, c);
        });

        cell.addEventListener("pointerenter", () => {
          if (!swiping || toolMode !== "cross" || won || gameOver) return;
          if (pets.has(k) || wrongCross.has(k)) return;
          if (swipeAdd && !manualCross.has(k)) {
            manualCross.add(k);
            render();
          } else if (!swipeAdd && manualCross.has(k)) {
            manualCross.delete(k);
            render();
          }
        });

        boardEl.appendChild(cell);
      }
    }
  }

  window.addEventListener("pointerup", () => {
    swiping = false;
  });

  modeCrossBtn.addEventListener("click", () => setMode("cross"));
  modeCatBtn.addEventListener("click", () => setMode("cat"));
  undoBtn.addEventListener("click", () => {
    if (history.length === 0) return;
    const snap = history.pop();
    manualCross = snap.manual;
    pets = snap.pets;
    wrongCross = snap.wrong;
    recomputeAutoCross();
    gameOver = false;
    render();
  });
  hintBtn.addEventListener("click", giveHint);
  resetBtn.addEventListener("click", () => loadLevel(levelIdx));
  nextBtn.addEventListener("click", () => loadLevel(levelIdx + 1));

  setMode("cross");
  loadLevel(0);
})();
