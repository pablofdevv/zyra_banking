(() => {
  const THEMES = [
    "magenta","blue","emerald","gold","violet","cyan","slate","crimson","rose","lime",
  ];

  let accountMeta = {};

  function normalizeTheme(t) {
    if (!t) return null;
    t = String(t).toLowerCase();
    return THEMES.includes(t) ? t : null;
  }

  function clearThemeClasses(el) {
    THEMES.forEach((th) => el.classList.remove(`ob-theme-${th}`));
  }

  function themeForAccount(acc, index) {
    const custom = normalizeTheme(acc && (acc.theme || acc.cardTheme || acc.color));
    if (custom) return custom;
    if (acc && (acc.type === "society" || (acc.name && /sociedad|society|banda|job/i.test(acc.name)))) {
      return "crimson";
    }
    if (acc && (acc.shared || acc.type === "shared")) return "violet";
    return THEMES[index % THEMES.length];
  }

  function enableTilt(el) {
    if (el.dataset.obTilt === "1") return;
    el.dataset.obTilt = "1";

    el.addEventListener("mousemove", (e) => {
      const r = el.getBoundingClientRect();
      const x = e.clientX - r.left;
      const y = e.clientY - r.top;
      const rotateX = ((y - r.height / 2) / (r.height / 2)) * -8;
      const rotateY = ((x - r.width / 2) / (r.width / 2)) * 8;
      el.classList.add("ob-tilting");
      el.style.transform = `perspective(1000px) rotateX(${rotateX}deg) rotateY(${rotateY}deg) scale3d(1.05, 1.05, 1.05)`;
    });

    el.addEventListener("mouseleave", () => {
      el.classList.remove("ob-tilting");
      el.style.transform = "perspective(1000px) rotateX(0deg) rotateY(0deg) scale3d(1, 1, 1)";
      el.style.transition = "transform 0.4s ease-in-out";
    });
  }

  function applyToCards() {
    const cards = document.querySelectorAll(".account-card");
    if (!cards.length) return;

    const list = Object.values(accountMeta);
    cards.forEach((card, i) => {
      enableTilt(card);

      const labelEl =
        card.querySelector(".header .label") ||
        card.querySelector(".card-label") ||
        card.querySelector(".card-info .card-label");
      const label = ((labelEl && labelEl.textContent) || "").trim().toLowerCase();

      let acc = null;
      for (const a of list) {
        if (a.name && a.name.toLowerCase() === label) {
          acc = a;
          break;
        }
      }
      if (!acc && list[i]) acc = list[i];

      const theme = themeForAccount(acc, i);
      clearThemeClasses(card);
      card.classList.add(`ob-theme-${theme}`);
    });
  }

  function ingestAccounts(payload) {
    accountMeta = {};
    const accounts = (payload && payload.accounts) || {};
    let i = 0;
    for (const key of Object.keys(accounts)) {
      const a = accounts[key];
      if (!a) continue;
      accountMeta[a.id || key] = {
        id: a.id || key,
        name: a.name || a.label || "",
        type: a.type || "personal",
        shared: !!a.shared,
        theme: a.theme || a.cardTheme || a.color || null,
        index: i++,
      };
    }
    setTimeout(applyToCards, 50);
    setTimeout(applyToCards, 200);
    setTimeout(applyToCards, 500);
  }

  window.addEventListener("message", (event) => {
    const data = event.data;
    if (!data) return;
    if (data.action === "openBankManager" && data.data) {
      ingestAccounts(data.data);
    }
  });

  const obs = new MutationObserver(() => {
    if (document.querySelector(".account-card")) applyToCards();
  });
  obs.observe(document.documentElement, { childList: true, subtree: true });

  window.__zyraCardFx = { applyToCards, ingestAccounts, THEMES };
})();
