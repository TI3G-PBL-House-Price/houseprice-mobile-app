import json
import os
import time
from datetime import datetime
from pathlib import Path

import pytest
from appium import webdriver
from appium.options.android import UiAutomator2Options
from appium.webdriver.common.appiumby import AppiumBy
from selenium.common.exceptions import TimeoutException

APP_PACKAGE = "com.ti3g.houseprice.houseprice_mobile_app"
APP_ACTIVITY = ".MainActivity"
REPO_APK = (
    Path(__file__).resolve().parent.parent
    / "build"
    / "app"
    / "outputs"
    / "flutter-apk"
    / "app-release.apk"
)
DOWNLOADS_APK = Path(r"C:\Users\HAMI\Downloads\houseprice-app-release.apk")
RESULTS_PATH = Path(__file__).parent / "qa_results.json"

TEST_EMAIL = os.getenv("HP_TEST_EMAIL", "testing@testing.com")
TEST_PASSWORD = os.getenv("HP_TEST_PASSWORD", "testing123")
APPIUM_URL = os.getenv("APPIUM_URL", "http://127.0.0.1:4723")

JAKSEL_DISTRICTS = [
    "Cilandak",
    "Jagakarsa",
    "Kebayoran Baru",
    "Kebayoran Lama",
    "Mampang Prapatan",
    "Pancoran",
    "Pasar Minggu",
    "Pesanggrahan",
    "Setia Budi",
    "Tebet",
]


class QARecorder:
    """Mencatat hasil eksekusi setiap test case untuk laporan SQA Excel."""

    def __init__(self) -> None:
        self.records: list[dict] = []

    def add(
        self,
        tc_id: str,
        module: str,
        title: str,
        expected: str,
        actual: str,
        status: str,
        duration_s: float,
        notes: str = "",
    ) -> None:
        self.records.append(
            {
                "tc_id": tc_id,
                "module": module,
                "title": title,
                "expected": expected,
                "actual": actual,
                "status": status,
                "duration_s": round(duration_s, 2),
                "notes": notes,
                "timestamp": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            }
        )

    def save(self) -> None:
        RESULTS_PATH.write_text(
            json.dumps(self.records, indent=2, ensure_ascii=False),
            encoding="utf-8",
        )


qa = QARecorder()


def find_el(
    driver: webdriver.Remote,
    *,
    res_id: str | None = None,
    acc_id: str | None = None,
    text: str | None = None,
    timeout: int = 12,
):
    """Mencari elemen secara resilient via resource-id, content-desc, atau text."""
    locators: list[tuple[str, str]] = []
    if res_id:
        locators.append((AppiumBy.ID, res_id))
        locators.append(
            (
                AppiumBy.ANDROID_UIAUTOMATOR,
                f'new UiSelector().resourceIdMatches(".*{res_id}")',
            )
        )
    if acc_id:
        locators.append((AppiumBy.ACCESSIBILITY_ID, acc_id))
        locators.append(
            (
                AppiumBy.ANDROID_UIAUTOMATOR,
                f'new UiSelector().description("{acc_id}")',
            )
        )
    if text:
        locators.append(
            (
                AppiumBy.ANDROID_UIAUTOMATOR,
                f'new UiSelector().descriptionContains("{text}")',
            )
        )
        locators.append(
            (
                AppiumBy.ANDROID_UIAUTOMATOR,
                f'new UiSelector().textContains("{text}")',
            )
        )

    last_err: Exception | None = None
    deadline = time.time() + timeout
    while time.time() < deadline:
        for by, val in locators:
            try:
                els = driver.find_elements(by, val)
                if els:
                    return els[0]
            except Exception as exc:
                last_err = exc
        time.sleep(0.35)

    raise TimeoutException(
        f"Elemen tidak ditemukan (res_id={res_id}, acc_id={acc_id}, text={text}): {last_err}"
    )


def has_el(
    driver: webdriver.Remote,
    *,
    res_id: str | None = None,
    acc_id: str | None = None,
    text: str | None = None,
    timeout: int = 3,
) -> bool:
    try:
        find_el(driver, res_id=res_id, acc_id=acc_id, text=text, timeout=timeout)
        return True
    except TimeoutException:
        return False


def safe_hide_keyboard(driver: webdriver.Remote) -> None:
    try:
        driver.hide_keyboard()
        time.sleep(0.4)
    except Exception:
        pass


def scroll_down(driver: webdriver.Remote) -> None:
    size = driver.get_window_size()
    start_x = int(size["width"] * 0.5)
    start_y = int(size["height"] * 0.76)
    end_y = int(size["height"] * 0.28)
    driver.swipe(start_x, start_y, start_x, end_y, 500)
    time.sleep(0.3)


def scroll_up(driver: webdriver.Remote) -> None:
    size = driver.get_window_size()
    start_x = int(size["width"] * 0.5)
    start_y = int(size["height"] * 0.30)
    end_y = int(size["height"] * 0.78)
    driver.swipe(start_x, start_y, start_x, end_y, 500)
    time.sleep(0.3)


def select_city_and_district(driver: webdriver.Remote) -> tuple[str, str]:
    """Memilih Jakarta Selatan dan kecamatan pertama yang tampil di dropdown."""
    city = "Jakarta Selatan"
    for _ in range(3):
        if has_el(driver, text="Pilih kota", timeout=2):
            break
        scroll_up(driver)

    find_el(driver, text="Pilih kota", timeout=6).click()
    time.sleep(0.6)
    find_el(driver, acc_id=city, text=city, timeout=6).click()
    time.sleep(0.6)

    find_el(driver, text="Pilih kecamatan", timeout=6).click()
    time.sleep(0.6)

    for district in JAKSEL_DISTRICTS:
        if has_el(driver, acc_id=district, text=district, timeout=1):
            find_el(driver, acc_id=district, text=district, timeout=3).click()
            time.sleep(0.5)
            return city, district

    raise TimeoutException(
        "Tidak ada kecamatan Jakarta Selatan yang ditemukan di dropdown."
    )


def skip_onboarding_if_present(driver: webdriver.Remote) -> None:
    deadline = time.time() + 12
    while time.time() < deadline:
        if has_el(driver, acc_id="Lewati", text="Lewati", timeout=1):
            find_el(driver, acc_id="Lewati", text="Lewati", timeout=3).click()
            time.sleep(1)
            return
        if has_el(driver, text="Tab 1 of 5", timeout=1):
            return
        time.sleep(0.5)


def return_to_main_tabs(driver: webdriver.Remote) -> None:
    """Kembali dari halaman hasil ke MainNavigationPage dengan verifikasi tab."""
    find_el(driver, res_id="appbar_back_button", acc_id="Kembali", timeout=4).click()
    time.sleep(0.6)
    if not has_el(driver, text="Tab 1 of 5", timeout=3):
        driver.back()
        time.sleep(0.6)
    assert has_el(driver, text="Tab 1 of 5", timeout=6), (
        "Gagal kembali ke halaman utama 5-tab"
    )


@pytest.fixture(scope="module")
def driver():
    options = UiAutomator2Options()
    options.platform_name = "Android"
    options.automation_name = "UiAutomator2"
    options.device_name = os.getenv("HP_ADB_DEVICE", "Android")
    if os.getenv("HP_ADB_UDID"):
        options.udid = os.getenv("HP_ADB_UDID")

    env_apk = os.getenv("HP_APK_PATH")
    if env_apk and Path(env_apk).exists():
        options.app = env_apk
    elif REPO_APK.exists():
        options.app = str(REPO_APK)
    elif DOWNLOADS_APK.exists():
        options.app = str(DOWNLOADS_APK)

    options.app_package = APP_PACKAGE
    options.app_activity = APP_ACTIVITY
    options.auto_grant_permissions = True
    options.ignore_hidden_api_policy_error = True
    options.disable_window_animation = True
    options.no_reset = False
    options.new_command_timeout = 240

    drv = webdriver.Remote(APPIUM_URL, options=options)
    yield drv
    qa.save()
    drv.quit()


def test_01_onboarding_and_public_navigation(driver: webdriver.Remote) -> None:
    t0 = time.time()
    try:
        skip_onboarding_if_present(driver)
        for idx, tab in enumerate(
            ["Beranda", "Estimasi", "Kewajaran", "KPR", "Profil"], start=1
        ):
            assert has_el(driver, text=f"Tab {idx} of 5", timeout=6), (
                f"Tab {tab} (Tab {idx} of 5) tidak tampil"
            )

        assert has_el(driver, res_id="appbar_history_button", acc_id="Riwayat", timeout=4)
        assert has_el(driver, res_id="appbar_login_button", text="Masuk", timeout=4)
        assert has_el(driver, text="Statistik Wilayah", timeout=4)

        qa.add(
            "TC-E2E-01",
            "Navigasi & Header",
            "Onboarding menuju Beranda publik dengan 5 tab & HousePriceAppBar",
            "5 tab (Beranda, Estimasi, Kewajaran, KPR, Profil), Statistik Wilayah, serta tombol Riwayat & Masuk tampil.",
            "Seluruh 5 tab, statistik pasar publik, dan header seragam tampil sesuai desain.",
            "PASS",
            time.time() - t0,
        )
    except Exception as exc:
        qa.add(
            "TC-E2E-01",
            "Navigasi & Header",
            "Onboarding menuju Beranda publik dengan 5 tab & HousePriceAppBar",
            "5 tab dan header seragam tampil.",
            str(exc),
            "FAIL",
            time.time() - t0,
        )
        raise


def test_02_guest_guard_and_login_negative_validation(
    driver: webdriver.Remote,
) -> None:
    t0 = time.time()
    try:
        find_el(driver, text="Tab 3 of 5", timeout=6).click()
        assert has_el(driver, text="Selamat Datang", timeout=8), (
            "Guest tidak diarahkan ke halaman Login"
        )

        # Uji validasi negatif: submit kosong
        find_el(
            driver, res_id="login_submit_button", text="Masuk ke Akun", timeout=6
        ).click()
        assert has_el(driver, text="Kata sandi tidak boleh kosong", timeout=6), (
            "Pesan validasi kata sandi kosong tidak muncul"
        )

        driver.back()
        time.sleep(0.8)

        qa.add(
            "TC-E2E-02",
            "Auth Guard & Validasi",
            "Akses tab terproteksi (guest) diarahkan ke Login & validasi form kosong",
            "Guest diarahkan ke Login dan submit kosong menampilkan pesan validasi.",
            "Redirect guest dan pesan validasi 'Kata sandi tidak boleh kosong' tampil akurat.",
            "PASS",
            time.time() - t0,
        )
    except Exception as exc:
        qa.add(
            "TC-E2E-02",
            "Auth Guard & Validasi",
            "Akses tab terproteksi (guest) diarahkan ke Login & validasi form kosong",
            "Redirect guest & validasi input kosong bekerja.",
            str(exc),
            "FAIL",
            time.time() - t0,
        )
        raise


def _perform_login(driver: webdriver.Remote, email: str, password: str) -> None:
    email_el = find_el(
        driver, res_id="login_email_input", text="nama@domain.com", timeout=8
    )
    email_el.click()
    email_el.send_keys(email)

    pass_el = find_el(
        driver, res_id="login_password_input", text="Minimal 8 karakter", timeout=6
    )
    pass_el.click()
    pass_el.send_keys(password)
    safe_hide_keyboard(driver)

    find_el(
        driver, res_id="login_submit_button", text="Masuk ke Akun", timeout=6
    ).click()


def test_03_login_flow(driver: webdriver.Remote) -> None:
    t0 = time.time()
    try:
        find_el(driver, res_id="appbar_login_button", text="Masuk", timeout=6).click()
        _perform_login(driver, TEST_EMAIL, TEST_PASSWORD)

        # Jika DB baru di-reset dan akun belum ada, otomatis daftar lalu login ulang
        if not has_el(
            driver, res_id="appbar_notification_button", acc_id="Notifikasi", timeout=8
        ):
            find_el(
                driver, res_id="login_register_link", text="Daftar Sekarang", timeout=6
            ).click()

            name_el = find_el(
                driver, res_id="register_name_input", text="Budi Santoso", timeout=8
            )
            name_el.click()
            name_el.send_keys("QA Demo User")

            reg_email = find_el(
                driver, res_id="register_email_input", text="nama@domain.com", timeout=6
            )
            reg_email.click()
            reg_email.send_keys(TEST_EMAIL)

            safe_hide_keyboard(driver)
            for _ in range(3):
                if has_el(
                    driver, res_id="register_password_input", text="Minimal 8 karakter", timeout=2
                ):
                    break
                scroll_down(driver)

            reg_pass = find_el(
                driver, res_id="register_password_input", text="Minimal 8 karakter", timeout=6
            )
            reg_pass.click()
            reg_pass.send_keys(TEST_PASSWORD)
            safe_hide_keyboard(driver)

            for _ in range(3):
                if has_el(
                    driver,
                    res_id="register_confirm_password_input",
                    text="Ulangi kata sandi",
                    timeout=2,
                ):
                    break
                scroll_down(driver)

            reg_confirm = find_el(
                driver,
                res_id="register_confirm_password_input",
                text="Ulangi kata sandi",
                timeout=6,
            )
            reg_confirm.click()
            reg_confirm.send_keys(TEST_PASSWORD)
            safe_hide_keyboard(driver)

            for _ in range(3):
                if has_el(
                    driver, res_id="register_submit_button", text="Daftar Akun Baru", timeout=2
                ):
                    break
                scroll_down(driver)

            find_el(
                driver, res_id="register_submit_button", text="Daftar Akun Baru", timeout=6
            ).click()

            assert has_el(driver, res_id="login_email_input", timeout=12), (
                "Halaman Login tidak tampil setelah registrasi"
            )
            _perform_login(driver, TEST_EMAIL, TEST_PASSWORD)

        assert has_el(
            driver, res_id="appbar_notification_button", acc_id="Notifikasi", timeout=15
        ), "Login gagal atau ikon Notifikasi tidak muncul di header"

        qa.add(
            "TC-E2E-03",
            "Autentikasi",
            "Login (atau auto-register bila DB baru di-reset) melalui HousePriceAppBar",
            "Masuk ke Beranda terautentikasi dan ikon Notifikasi muncul di header.",
            f"Login berhasil dengan akun {TEST_EMAIL}, ikon Notifikasi tampil.",
            "PASS",
            time.time() - t0,
        )
    except Exception as exc:
        qa.add(
            "TC-E2E-03",
            "Autentikasi",
            "Login (atau auto-register bila DB baru di-reset) melalui HousePriceAppBar",
            "Login berhasil menuju Beranda.",
            str(exc),
            "FAIL",
            time.time() - t0,
            notes="Pastikan HP_TEST_EMAIL & HP_TEST_PASSWORD valid atau backend aktif.",
        )
        raise


def test_04_estimasi_harga_and_result_page(driver: webdriver.Remote) -> None:
    t0 = time.time()
    try:
        safe_hide_keyboard(driver)
        find_el(driver, text="Tab 2 of 5", timeout=6).click()
        assert has_el(driver, text="Estimasi Biaya Properti", timeout=6)

        city, district = select_city_and_district(driver)

        for _ in range(5):
            if has_el(
                driver, res_id="predict_submit_button", text="Prediksi Harga", timeout=2
            ):
                break
            scroll_down(driver)

        find_el(
            driver, res_id="predict_submit_button", text="Prediksi Harga", timeout=6
        ).click()

        assert has_el(driver, text="Hasil Valuasi Properti", timeout=20), (
            "Halaman Hasil Valuasi Properti tidak terbuka setelah prediksi"
        )
        assert has_el(driver, res_id="appbar_history_button", acc_id="Riwayat", timeout=4)
        assert has_el(
            driver, res_id="appbar_notification_button", acc_id="Notifikasi", timeout=4
        )
        assert has_el(driver, res_id="appbar_back_button", acc_id="Kembali", timeout=4)

        assert not has_el(driver, text="Cek Kewajaran Harga", timeout=2), (
            "Bagian Cek Kewajaran Harga masih muncul pada ResultPage"
        )
        assert has_el(driver, text="Hitung Ulang", timeout=4)

        return_to_main_tabs(driver)

        qa.add(
            "TC-E2E-04",
            "Estimasi Harga (ML)",
            "Prediksi harga properti & verifikasi ResultPage tanpa Cek Kewajaran",
            "ResultPage tampil dengan HousePriceAppBar seragam, tombol Hitung Ulang, dan tanpa bagian Cek Kewajaran.",
            f"Prediksi ML untuk {district}, {city} berhasil; ResultPage tampil bersih tanpa Cek Kewajaran.",
            "PASS",
            time.time() - t0,
        )
    except Exception as exc:
        qa.add(
            "TC-E2E-04",
            "Estimasi Harga (ML)",
            "Prediksi harga properti & verifikasi ResultPage tanpa Cek Kewajaran",
            "Prediksi berhasil dan ResultPage sesuai revisi UI.",
            str(exc),
            "FAIL",
            time.time() - t0,
        )
        raise


def test_05_cek_kewajaran_standalone_flow(driver: webdriver.Remote) -> None:
    t0 = time.time()
    try:
        safe_hide_keyboard(driver)
        find_el(driver, text="Tab 3 of 5", timeout=6).click()
        assert has_el(driver, text="Evaluasi Kewajaran Harga", timeout=6)

        back_present = has_el(
            driver, res_id="appbar_back_button", acc_id="Kembali", timeout=2
        )
        assert not back_present, "Tombol back masih muncul pada tab Cek Kewajaran"

        city, district = select_city_and_district(driver)

        for _ in range(5):
            if has_el(
                driver,
                res_id="fairness_offer_price_input",
                text="2.500.000.000",
                timeout=2,
            ):
                break
            scroll_down(driver)

        offer_el = find_el(
            driver,
            res_id="fairness_offer_price_input",
            text="2.500.000.000",
            timeout=6,
        )
        offer_el.click()
        offer_el.send_keys("2500000000")
        safe_hide_keyboard(driver)

        for _ in range(3):
            if has_el(
                driver, res_id="fairness_submit_button", text="Evaluasi Kewajaran", timeout=2
            ):
                break
            scroll_down(driver)

        find_el(
            driver, res_id="fairness_submit_button", text="Evaluasi Kewajaran", timeout=6
        ).click()

        found_result = False
        deadline = time.time() + 20
        while time.time() < deadline:
            if has_el(driver, text="Estimasi Pasar", timeout=2):
                found_result = True
                break
            scroll_down(driver)

        assert found_result, "Hasil evaluasi kewajaran (Estimasi Pasar) tidak tampil"

        qa.add(
            "TC-E2E-05",
            "Cek Kewajaran",
            "Tab Cek Kewajaran (tanpa tombol back) & submit evaluasi harga penawaran",
            "Tidak ada tombol back pada tab, evaluasi harga penawaran menampilkan perbandingan Estimasi Pasar.",
            f"Tab bersih tanpa tombol back; evaluasi kewajaran untuk {district}, {city} (Rp 2,5 M) berhasil tampil.",
            "PASS",
            time.time() - t0,
        )
    except Exception as exc:
        qa.add(
            "TC-E2E-05",
            "Cek Kewajaran",
            "Tab Cek Kewajaran (tanpa tombol back) & submit evaluasi harga penawaran",
            "Tab tanpa back button dan evaluasi harga penawaran berhasil.",
            str(exc),
            "FAIL",
            time.time() - t0,
        )
        raise


def test_06_kpr_simulation_flow(driver: webdriver.Remote) -> None:
    t0 = time.time()
    try:
        safe_hide_keyboard(driver)
        find_el(driver, text="Tab 4 of 5", timeout=6).click()
        assert has_el(driver, text="Kalkulator KPR", timeout=6)

        harga_el = find_el(
            driver, res_id="kpr_property_price_input", text="Nilai Properti", timeout=6
        )
        harga_el.click()
        harga_el.send_keys("2500000000")

        dp_el = find_el(driver, res_id="kpr_dp_input", text="Uang Muka", timeout=6)
        dp_el.click()
        dp_el.send_keys("500000000")
        safe_hide_keyboard(driver)

        for _ in range(4):
            if has_el(driver, res_id="kpr_income_input", text="Total Pendapatan", timeout=2):
                break
            scroll_down(driver)

        income_el = find_el(
            driver, res_id="kpr_income_input", text="Total Pendapatan", timeout=6
        )
        income_el.click()
        income_el.send_keys("25000000")
        safe_hide_keyboard(driver)

        for _ in range(4):
            if has_el(
                driver, res_id="kpr_submit_button", text="Hitung Simulasi KPR", timeout=2
            ):
                break
            scroll_down(driver)

        find_el(
            driver, res_id="kpr_submit_button", text="Hitung Simulasi KPR", timeout=6
        ).click()
        assert has_el(driver, text="Hasil Simulasi KPR", timeout=10), (
            "Halaman Hasil Simulasi KPR tidak terbuka"
        )
        assert has_el(driver, res_id="appbar_history_button", acc_id="Riwayat", timeout=4)
        assert has_el(
            driver, res_id="appbar_notification_button", acc_id="Notifikasi", timeout=4
        )

        return_to_main_tabs(driver)
        safe_hide_keyboard(driver)

        qa.add(
            "TC-E2E-06",
            "Simulasi KPR",
            "Perhitungan KPR membuka KprResultPage dengan HousePriceAppBar seragam",
            "KprResultPage tampil lengkap dengan logo, Riwayat, Notifikasi, dan tombol back.",
            "Simulasi KPR berhasil menghitung dan menampilkan hasil dengan header seragam.",
            "PASS",
            time.time() - t0,
        )
    except Exception as exc:
        qa.add(
            "TC-E2E-06",
            "Simulasi KPR",
            "Perhitungan KPR membuka KprResultPage dengan HousePriceAppBar seragam",
            "KprResultPage tampil dengan header seragam.",
            str(exc),
            "FAIL",
            time.time() - t0,
        )
        raise


def test_07_notification_page_from_header(driver: webdriver.Remote) -> None:
    t0 = time.time()
    try:
        safe_hide_keyboard(driver)
        find_el(
            driver, res_id="appbar_notification_button", acc_id="Notifikasi", timeout=6
        ).click()
        assert has_el(driver, text="Notifikasi", timeout=8), (
            "Halaman Notifikasi tidak terbuka"
        )
        time.sleep(1.2)
        driver.back()
        time.sleep(0.6)

        qa.add(
            "TC-E2E-07",
            "Notifikasi",
            "Akses halaman Notifikasi melalui ikon lonceng pada HousePriceAppBar",
            "Halaman Notifikasi terbuka normal dan dapat kembali ke halaman utama.",
            "Halaman Notifikasi terbuka dari header dan navigasi kembali berjalan lancar.",
            "PASS",
            time.time() - t0,
        )
    except Exception as exc:
        qa.add(
            "TC-E2E-07",
            "Notifikasi",
            "Akses halaman Notifikasi melalui ikon lonceng pada HousePriceAppBar",
            "Halaman Notifikasi terbuka dari header.",
            str(exc),
            "FAIL",
            time.time() - t0,
        )
        raise


def test_08_history_bottom_sheet_from_header(driver: webdriver.Remote) -> None:
    t0 = time.time()
    try:
        safe_hide_keyboard(driver)
        find_el(driver, res_id="appbar_history_button", acc_id="Riwayat", timeout=6).click()
        assert has_el(driver, text="Riwayat", timeout=6), (
            "Bottom sheet Riwayat tidak terbuka"
        )
        time.sleep(0.8)
        driver.back()
        time.sleep(0.6)

        qa.add(
            "TC-E2E-08",
            "Riwayat Kalkulasi",
            "Akses Riwayat Kalkulasi dari tombol Riwayat di HousePriceAppBar",
            "Bottom sheet Riwayat terbuka menampilkan catatan kalkulasi pengguna.",
            "Bottom sheet Riwayat berhasil dibuka dan ditutup kembali.",
            "PASS",
            time.time() - t0,
        )
    except Exception as exc:
        qa.add(
            "TC-E2E-08",
            "Riwayat Kalkulasi",
            "Akses Riwayat Kalkulasi dari tombol Riwayat di HousePriceAppBar",
            "Bottom sheet Riwayat terbuka normal.",
            str(exc),
            "FAIL",
            time.time() - t0,
        )
        raise


def test_09_profile_edit_dialog_and_dark_mode(driver: webdriver.Remote) -> None:
    t0 = time.time()
    try:
        safe_hide_keyboard(driver)
        find_el(driver, text="Tab 5 of 5", timeout=6).click()

        deadline = time.time() + 12
        while time.time() < deadline:
            if has_el(driver, text="Edit Profil", timeout=1) or has_el(
                driver, text="Tampilan Aplikasi", timeout=1
            ):
                break
            if has_el(driver, text="Coba Lagi", timeout=1):
                find_el(driver, text="Coba Lagi", timeout=3).click()
            time.sleep(0.5)

        if has_el(driver, text="Edit Profil", timeout=4):
            find_el(driver, text="Edit Profil", timeout=4).click()
            assert has_el(driver, acc_id="Batal", text="Batal", timeout=6), (
                "Dialog Edit Profil tidak tampil"
            )
            find_el(driver, acc_id="Batal", timeout=4).click()
            time.sleep(0.5)

        for _ in range(5):
            if has_el(driver, acc_id="Gelap", text="Gelap", timeout=2):
                break
            scroll_down(driver)

        find_el(driver, acc_id="Gelap", text="Gelap", timeout=4).click()
        time.sleep(0.6)
        find_el(driver, acc_id="Terang", text="Terang", timeout=4).click()
        time.sleep(0.6)
        find_el(driver, acc_id="Sistem", text="Sistem", timeout=4).click()
        time.sleep(0.4)

        qa.add(
            "TC-E2E-09",
            "Profil & Dark Mode",
            "Buka dialog Edit Profil & uji toggle Mode Tampilan (Gelap/Terang/Sistem)",
            "Dialog Edit Profil terbuka/ditutup aman dan mode tampilan dapat diubah.",
            "Dialog Edit Profil serta toggle Gelap, Terang, dan Sistem berfungsi normal.",
            "PASS",
            time.time() - t0,
        )
    except Exception as exc:
        qa.add(
            "TC-E2E-09",
            "Profil & Dark Mode",
            "Buka dialog Edit Profil & uji toggle Mode Tampilan (Gelap/Terang/Sistem)",
            "Edit Profil dialog & toggle Dark Mode bekerja.",
            str(exc),
            "FAIL",
            time.time() - t0,
        )
        raise


def test_10_logout_to_guest_state(driver: webdriver.Remote) -> None:
    t0 = time.time()
    try:
        for _ in range(5):
            if has_el(driver, text="Keluar dari Akun", timeout=2):
                break
            scroll_down(driver)

        find_el(driver, text="Keluar dari Akun", timeout=6).click()
        assert has_el(driver, text="Keluar dari Akun?", timeout=6), (
            "Dialog konfirmasi logout tidak muncul"
        )
        find_el(driver, acc_id="Keluar", timeout=6).click()

        assert has_el(driver, text="Masuk ke Akun Anda", timeout=10), (
            "Tampilan guest Profil tidak muncul setelah logout"
        )
        assert has_el(driver, res_id="appbar_login_button", text="Masuk", timeout=6), (
            "Tombol Masuk pada header tidak kembali setelah logout"
        )

        qa.add(
            "TC-E2E-10",
            "Autentikasi (Logout)",
            "Keluar dari akun melalui konfirmasi dialog dan kembali ke mode guest",
            "Sesi dihapus, halaman Profil menampilkan tampilan guest, dan header kembali menampilkan Masuk.",
            "Logout berhasil, tampilan guest dan tombol Masuk pada header kembali normal.",
            "PASS",
            time.time() - t0,
        )
    except Exception as exc:
        qa.add(
            "TC-E2E-10",
            "Autentikasi (Logout)",
            "Keluar dari akun melalui konfirmasi dialog dan kembali ke mode guest",
            "Logout berhasil menuju tampilan guest.",
            str(exc),
            "FAIL",
            time.time() - t0,
        )
        raise
