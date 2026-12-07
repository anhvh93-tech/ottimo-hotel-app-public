// Test fixture (FB-INV-014, SEC FB-R5-SEC-DATA-04): the approved counting texts, character for character, copied from
// rounds/round-05/reviews/CPY-on-fb-inv-014-copy.md section 1 (EN/VI = SEC Appendix A/B verbatim). RU C1 uses
// "идентифицировать вас" – the variant SEC accepts without a re-read; INV accepted KO/ZH/RU without native review
// (decision-log 08/12). Tests compare the copy files and the built pages with these strings: any change in the copy
// must change this file too, and then SEC re-reads (and the notice gets a new label).
import type { Lang } from '../lib/i18n';

/** C1 – last sentence of the Cookies section of the privacy notice. */
export const COUNTING_SENTENCE: Record<Lang, string> = {
  en: 'To see how the website is used, we count page views and taps as daily totals only – without cookies, IP addresses or anything that identifies you.',
  vi: 'Để biết website được xem thế nào, OTTIMO chỉ đếm tổng lượt xem và lượt bấm theo ngày – không dùng cookie, không lưu địa chỉ IP hay bất cứ thông tin nào nhận diện bạn.',
  ko: '웹사이트 이용 현황을 파악하기 위해 페이지 조회와 클릭을 일별 합계로만 집계합니다. 이때 쿠키, IP 주소, 고객님을 식별할 수 있는 어떠한 정보도 사용하지 않습니다.',
  zh: '为了解网站的使用情况，我们仅以每日总数的形式统计页面浏览量和点击次数，不使用 Cookie、IP 地址或任何可识别您身份的信息。',
  ru: 'Чтобы понимать, как используется сайт, мы считаем просмотры страниц и нажатия только в виде общих итогов за день — без файлов cookie, IP-адресов и каких-либо данных, позволяющих идентифицировать вас.',
};

/** C2 – `footer.counting`. */
export const COUNTING_FOOTER: Record<Lang, string> = {
  en: 'No cookies. Visits are counted as daily totals only.',
  vi: 'Không dùng cookie. Lượt truy cập chỉ được đếm thành tổng theo ngày.',
  ko: '쿠키를 사용하지 않습니다. 방문 수는 일별 합계로만 집계됩니다.',
  zh: '本网站不使用 Cookie，访问量仅按每日总数统计。',
  ru: 'Без файлов cookie. Посещения учитываются только как общий итог за день.',
};

/** The word for "cookie" in each language's C1 (CPY 6). */
export const COOKIE_WORD: Record<Lang, string> = {
  en: 'cookies',
  vi: 'cookie',
  ko: '쿠키',
  zh: 'Cookie',
  ru: 'cookie',
};
