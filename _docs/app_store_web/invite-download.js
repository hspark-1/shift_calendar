"use strict";

const app_store_url = "https://apps.apple.com/kr/app/id6831957246";
const official_apk_origin = "https://www.shiftmate.co.kr";
const release_version_pattern = /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$/;

async function requestJson(path, options = {}) {
  const controller = new AbortController();
  const timeout = window.setTimeout(() => controller.abort(), 8_000);

  try {
    const response = await fetch(path, {
      ...options,
      cache: "no-store",
      credentials: "omit",
      redirect: "error",
      referrerPolicy: "no-referrer",
      signal: controller.signal,
    });
    return {
      status: response.status,
      retry_after: response.headers.get("Retry-After"),
      body: response.status === 200 ? await response.json() : null,
    };
  } finally {
    window.clearTimeout(timeout);
  }
}

function mountRequest(load, focus_target) {
  const retry = document.getElementById("retry");

  async function refresh() {
    if (retry.disabled) return;
    const retry_had_focus = document.activeElement === retry;
    retry.disabled = true;
    try {
      retry.hidden = !(await load());
    } finally {
      retry.disabled = false;
      if (retry_had_focus && retry.hidden && document.activeElement === document.body) {
        focus_target.focus();
      }
    }
  }

  retry.addEventListener("click", refresh);
  void refresh();
}

function readInviteToken(pathname) {
  const match = /^\/invite\/([^/]+)$/.exec(pathname);
  if (!match) return null;

  try {
    const token = decodeURIComponent(match[1]);
    return token !== "." && token !== ".." && !/[\s/\\?#\u0000-\u001f\u007f]/u.test(token)
      ? token
      : null;
  } catch {
    return null;
  }
}

function getDevice() {
  const user_agent = navigator.userAgent;
  if (/Android/i.test(user_agent) || navigator.userAgentData?.platform === "Android") return "android";
  if (/iPhone|iPad|iPod/i.test(user_agent) || (/Macintosh/i.test(user_agent) && navigator.maxTouchPoints > 1)) {
    return "ios";
  }
  return "desktop";
}

function buildAppLink(token, configured_origin) {
  if (!configured_origin) return null;

  try {
    const url = new URL(configured_origin);
    if (url.protocol !== "https:" || !url.hostname.endsWith(".shiftmate.co.kr") ||
        url.origin === window.location.origin || configured_origin !== url.origin) return null;
    return `${url.origin}/invite/${encodeURIComponent(token)}`;
  } catch {
    return null;
  }
}

function mountInvite() {
  const title = document.getElementById("status-title");
  const detail = document.getElementById("status-detail");
  const invite_actions = document.getElementById("invite-actions");
  const token = readInviteToken(window.location.pathname);
  const device = getDevice();

  function showUnavailable() {
    title.textContent = "이 초대 링크를 사용할 수 없어요";
    detail.textContent = "초대한 사람에게 새 링크를 요청해 주세요.";
    return false;
  }

  function showValid(invite_type) {
    title.textContent = invite_type === "FRIEND_INVITE" ? "친구 초대가 도착했어요" : "그룹 초대가 도착했어요";
    if (device === "desktop") {
      detail.textContent = "휴대폰에서 카카오톡 초대 메시지를 열어 ShiftMate로 이어서 진행해 주세요.";
      return;
    }

    detail.textContent = "ShiftMate에서 교대근무 일정을 함께 확인해 보세요.";
    const open_app = document.getElementById("open-app");
    const install_app = document.getElementById("install-app");
    const app_link = buildAppLink(token, document.body.dataset.appLinkOrigin);
    if (app_link) {
      open_app.href = app_link;
      open_app.hidden = false;
      install_app.classList.add("action-secondary");
    } else {
      document.getElementById("resume-help").textContent =
        "앱이 설치되어 있으면 카카오톡으로 돌아가 같은 초대 버튼을 다시 눌러 주세요.";
    }
    install_app.href = device === "ios" ? app_store_url : "/download";
    install_app.textContent = device === "ios" ? "App Store에서 설치" : "Android APK 설치 안내";
    document.getElementById("browser-help").hidden = !/KAKAOTALK/i.test(navigator.userAgent);
    document.getElementById("mobile-actions").hidden = false;
    document.getElementById("mobile-help").hidden = false;
    invite_actions.hidden = false;
  }

  mountRequest(async () => {
    if (!token) return showUnavailable();
    title.textContent = "초대를 확인하고 있어요";
    detail.textContent = "잠시만 기다려 주세요.";

    try {
      const result = await requestJson("/invitation-status", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ invite_token: token }),
      });
      if ([400, 404, 413, 415].includes(result.status)) return showUnavailable();
      if (result.status === 429) {
        title.textContent = "초대 확인 요청이 많아요";
        const wait_seconds = Number(result.retry_after);
        detail.textContent = Number.isSafeInteger(wait_seconds) && wait_seconds > 0
          ? `${wait_seconds}초 뒤에 다시 확인해 주세요.`
          : "잠시 후 다시 확인해 주세요.";
        return true;
      }

      const invite_type = result.body?.data?.invite_type;
      if (result.body?.success === true && (invite_type === "FRIEND_INVITE" || invite_type === "GROUP_INVITE")) {
        showValid(invite_type);
        return false;
      }
    } catch {
      // Network and JSON failures share the same retry action.
    }

    title.textContent = "지금은 초대를 확인할 수 없어요";
    detail.textContent = "연결 상태를 확인하고 잠시 후 다시 시도해 주세요.";
    return true;
  }, title);
}

function getApkRelease(body) {
  const data = body?.data;
  if (body?.success !== true || data?.schema_version !== 2 || data.platform !== "ANDROID" || data.update_method !== "APK") {
    return null;
  }

  const { latest_version, latest_build_number, latest_release_build_number, apk_size_bytes, update_url } = data;
  if (typeof latest_version !== "string" || !release_version_pattern.test(latest_version) ||
      !Number.isSafeInteger(latest_build_number) || latest_build_number < 1 || latest_build_number > 2_147_483_647 ||
      !Number.isSafeInteger(apk_size_bytes) || apk_size_bytes < 1 || apk_size_bytes > 536_870_912) return null;

  const expected_url = `${official_apk_origin}/download/ShiftMate-${latest_version}-${latest_build_number}-android.apk`;
  if (update_url !== expected_url) return null;
  if (latest_release_build_number != null && (!Number.isSafeInteger(latest_release_build_number) ||
      latest_release_build_number < 1 || latest_release_build_number > 2_147_483_647)) return null;

  return {
    url: expected_url,
    display_version: latest_release_build_number == null ? latest_version : `${latest_version} (${latest_release_build_number})`,
    display_size: `${new Intl.NumberFormat("ko-KR", { maximumFractionDigits: 1 }).format(apk_size_bytes / 1_000_000)} MB`,
  };
}

function mountDownload() {
  const status = document.getElementById("release-status");
  const release_info = document.getElementById("release-info");
  const release_actions = document.getElementById("release-actions");
  const download = document.getElementById("apk-download");

  document.getElementById("release-content").hidden = false;
  mountRequest(async () => {
    status.classList.remove("visually-hidden");
    status.textContent = "다운로드 정보를 확인하고 있어요.";

    try {
      const result = await requestJson("/download/release");
      const release = getApkRelease(result.body);
      if (release) {
        document.getElementById("release-version").textContent = release.display_version;
        document.getElementById("apk-size").textContent = release.display_size;
        download.href = release.url;
        download.hidden = false;
        release_info.hidden = false;
        status.classList.add("visually-hidden");
        status.textContent = "다운로드 정보를 확인했어요.";
        release_actions.hidden = false;
        return false;
      }
    } catch {
      // Download remains unavailable until the release policy can be verified.
    }

    status.textContent = "다운로드 정보를 확인할 수 없어요. 잠시 후 다시 시도해 주세요.";
    release_actions.hidden = false;
    return true;
  }, download);
}

if (document.body.dataset.page === "invite") {
  mountInvite();
} else if (document.body.dataset.page === "download") {
  mountDownload();
}
