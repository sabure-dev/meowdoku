// Auto-fetches the latest active Android release directly from Supabase so
// you NEVER have to edit the landing page after publishing a new APK!
const SUPABASE_URL = "https://csankeglfgcgqpinhaas.supabase.co";
const SUPABASE_PUBLISHABLE_KEY = "sb_publishable_e9QTSceNbj_8-JZKfUnN5Q_dP-CMYqm";

function formatDateRu(iso) {
  if (!iso) return "Актуальный релиз";
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return "Актуальный релиз";
  return d.toLocaleDateString("ru-RU", {
    day: "numeric",
    month: "long",
    year: "numeric",
  });
}

async function loadLatestRelease() {
  const versionChip = document.getElementById("version-chip");
  const statusDot = document.getElementById("status-dot");
  const downloadBtn = document.getElementById("download-btn");
  const downloadLabel = document.getElementById("download-label");
  const changelogVersion = document.getElementById("changelog-version");
  const changelogDate = document.getElementById("changelog-date");
  const changelogText = document.getElementById("changelog-text");

  try {
    const endpoint =
      `${SUPABASE_URL}/rest/v1/app_releases` +
      `?platform=eq.android&is_active=eq.true&order=build_number.desc&limit=1`;

    const res = await fetch(endpoint, {
      headers: {
        apikey: SUPABASE_PUBLISHABLE_KEY,
        Authorization: `Bearer ${SUPABASE_PUBLISHABLE_KEY}`,
      },
    });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);

    const rows = await res.json();
    const release = Array.isArray(rows) ? rows[0] : null;
    if (!release || !release.download_url || !release.download_url.startsWith("https://")) {
      throw new Error("No active release found");
    }

    const ver = `v${release.version_name}`;
    versionChip.textContent = `Актуальная версия: ${ver}`;
    statusDot.classList.add("live");

    downloadBtn.href = release.download_url;
    downloadBtn.setAttribute("download", `meowdoku-${release.version_name}.apk`);
    downloadBtn.removeAttribute("aria-disabled");
    downloadLabel.textContent = `Скачать APK (${ver})`;

    changelogVersion.textContent = ver;
    changelogDate.textContent = formatDateRu(release.created_at);
    changelogText.textContent =
      (release.changelog || "").trim() || "Свежая сборка с улучшениями и исправлениями.";
  } catch (err) {
    versionChip.textContent = "Не удалось загрузить релиз";
    downloadLabel.textContent = "Попробуйте обновить страницу";
    changelogText.textContent =
      "Сервер обновлений временно недоступен. Обновите страницу через минуту или установите свежую сборку прямо из приложения Meowdoku.";
    console.warn("Meowdoku release check failed:", err);
  }
}

loadLatestRelease();
