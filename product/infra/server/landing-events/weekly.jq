# FB-INV-014 weekly summary (DATA spec B3) from the daily CSV files – used ONLY by bin/landing-events-weekly.sh.
# jq -n --rawfile csv landing-daily.csv --rawfile flags landing-daily-flags.csv --rawfile donelist landing-daily-done.txt
#       --rawfile smoke <UTC times of 204 smoke POSTs, one per line> --arg ws <Monday YYYY-MM-DD> --arg desk <n or "">
# → {subject, text, html}. Numbers, Vietnam days and group names only (the CSV holds nothing else).
# Rules:
#   - a day counts when it is in landing-daily-done.txt (a done day with no signal has no CSV row) and has no flag
#     spike / dominant / dominant_pv; flagged days are named in line 9 and left out of every number of the week;
#   - every 204 smoke POST of state/landing-events.log takes 1 off pv,home,en,direct,d of its Vietnam day (SEC R5-05),
#     never below 0; the number taken off this week is written in line 9;
#   - the comparison (line 1) is between the DAILY AVERAGES of the usable days of the two weeks (equal to the totals
#     when both have 7); no usable day the week before → "chưa có tuần trước", none this week → "không so được"
#     (ARC WK-02: never "-100 %" for a week without data), never a division by zero;
#   - "trên 100 lượt xem" = per 100 views of the home page (pv/home, every source), rounded; no home view → "–".
def addd($n): strptime("%Y-%m-%d") | mktime + $n * 86400 | strftime("%Y-%m-%d");
def dm: "\(.[8:10])/\(.[5:7])";
def lines_of: split("\n") | map(sub("\r$"; "")) | map(select(length > 0));
def sum: add // 0;
def pct($a; $b): if $b > 0 then "\(($a * 100 / $b) | round) %" else "–" end;
def per100($x; $base): if $base > 0 then ($x * 100 / $base) | round | tostring else "–" end;

($csv | lines_of | .[1:] | map(split(",") | {d: .[0], e: .[1], p: .[2], l: .[3], s: .[4], v: .[5], n: (.[6] | tonumber)})) as $rows
| ($flags | lines_of | .[1:] | map(split(",")) | map(select(.[1] == "spike" or .[1] == "dominant" or .[1] == "dominant_pv"))) as $bad
| ($donelist | lines_of) as $done_days
| ($smoke | lines_of | map(strptime("%Y-%m-%dT%H:%M:%SZ") | mktime + 25200 | strftime("%Y-%m-%d"))) as $smoke_days
| [range(0; 7) as $i | $ws | addd($i)] as $cur_days
| [range(-7; 0) as $i | $ws | addd($i)] as $prev_days
| def flagged($d): [$bad[] | select(.[0] == $d) | .[1]] | unique;
  def usable($days): [$days[] | select(. as $d | ($done_days | index([$d])) != null and (flagged($d) | length) == 0)];
  # rows of the usable days, with the smoke POSTs of each day taken off pv,home,en,direct,d
  def week_rows($days):
    usable($days) as $u
    | [$rows[] | select(.d as $d | $u | index([$d]) != null)
       | if .e == "pv" and .p == "home" and .l == "en" and .s == "direct" and .v == "d"
         then (.d as $d | [$smoke_days[] | select(. == $d)] | length) as $k | .n = ([.n - $k, 0] | max) else . end];
  def taken_off($days):
    usable($days) as $u
    | [$u[] as $d | ([$smoke_days[] | select(. == $d)] | length) as $k | select($k > 0)
       | ([$rows[] | select(.d == $d and .e == "pv" and .p == "home" and .l == "en" and .s == "direct" and .v == "d") | .n] | sum) as $n
       | [$k, $n] | min] | sum;
  def n(f): [.[] | select(f) | .n] | sum;

  week_rows($cur_days) as $w
| week_rows($prev_days) as $pw
| (usable($cur_days) | length) as $nu
| (usable($prev_days) | length) as $npu
| ($w | n(.e == "pv" and .s != "self")) as $entries
| ($pw | n(.e == "pv" and .s != "self")) as $prev_entries
| ($w | n(.e == "pv")) as $views
| ($w | n(.e == "pv" and .p == "home")) as $home
| ($w | n(.e == "plan")) as $plan
| ($w | [.[] | select(.e == "zalo" or .e == "call" or .e == "whatsapp" or .e == "telegram" or .e == "viber" or .e == "email") | .n] | sum) as $contact
| (if $npu == 0 then "chưa có tuần trước"
   elif $nu == 0 then "không so được, tuần này không có ngày dùng được"
   elif $prev_entries == 0 then "tuần trước 0"
   else (((($entries / ([$nu, 1] | max)) - ($prev_entries / $npu)) * 100 / ($prev_entries / $npu)) | round)
        | if . > 0 then "+\(.) %" else "\(.) %" end end) as $cmp
| ([$w[] | select(.e == "faq")] | group_by(.p) | map({q: .[0].p, n: (map(.n) | sum)})
   | sort_by(-.n, (.q[1:] | tonumber)) | .[:3] | map("câu \(.q[1:]) \(.n)") | join(", ")) as $faq
| ($cur_days | map(select(flagged(.) | length > 0) | "\(dm) (\(flagged(.) | join(", ")))")) as $flag_notes
| ($cur_days | map(select(. as $d | ($done_days | index([$d])) == null))) as $missing
| taken_off($cur_days) as $smoke_n
| ([ (if ($flag_notes | length) > 0 then "ngày có dấu hiệu bất thường, chưa tính: \($flag_notes | join(", "))" else "không có ngày bất thường" end),
     (if ($missing | length) > 0 then "thiếu dữ liệu \($missing | length) ngày (\($missing | map(dm) | join(", ")))" else "đủ 7 ngày dữ liệu" end),
     (if $npu == 0 then "tuần trước không có dữ liệu"
      elif $npu < 7 or $nu < 7 then "so sánh theo trung bình mỗi ngày (tuần này \($nu) ngày, tuần trước \($npu) ngày)"
      else empty end),
     (if $smoke_n > 0 then "đã trừ \($smoke_n) lượt thử" else empty end),
     (if $desk == "" then "số yêu cầu trong Desk không đọc được" else empty end)
   ] | join(" · ")) as $note
| ("OTTIMO – ottimo.vn, tuần \($cur_days[0] | dm)–\($cur_days[6] | dm)") as $title
| [ "\($title)  (\(if $npu == 0 then "chưa có tuần trước" else "so với tuần trước" end))",
    "",
    "1. Lượt vào trang (không tính lượt chuyển trang nội bộ)   \($entries)   (\($cmp))",
    "   Lượt xem trang (tính cả đổi ngôn ngữ, trang privacy)    \($views)",
    "2. Nguồn (lượt vào):   " + ([["google","google"],["facebook","facebook"],["zalo","zalo"],["instagram","instagram"],["qr","qr"],["other","khác"],["direct","không rõ"]]
        | map(.[0] as $s | "\(.[1]) \($w | n(.e == "pv" and .s == $s))") | join(" · ")),
    "3. Ngôn ngữ trang:     " + (["en","vi","ko","zh","ru"] | map(. as $l | "\(ascii_upcase) \($w | n(.e == "pv" and .l == $l))") | join(" · "))
      + "      Thiết bị: di động \(pct($w | n(.e == "pv" and .v == "m"); $views)) · máy tính \(pct($w | n(.e == "pv" and .v == "d"); $views))",
    "4. Kéo tới mục (trên 100 lượt xem trang chủ):",
    "   " + ([["why","Why"],["rooms","Rooms"],["amenities","Amenities"],["location","Location"],["book","Plan your stay"],["faq","FAQ"],["contact","Contact"]]
        | map(.[0] as $p | "\(.[1]) \(per100($w | n(.e == "sec" and .p == $p); $home))") | join(" · ")),
    "5. Hạng phòng – mở ảnh / hỏi phòng:",
    "   " + ([["standard-studio-city-view","City Studio"],["standard-studio-garden-view","Garden Studio"],["premium-one-bedroom-1","Premium One-Bedroom"],["signature-two-bedrooms","Signature Two-Bedroom"]]
        | map(.[0] as $p | "\(.[1]) \($w | n(.e == "gallery" and .p == $p))/\($w | n(.e == "room" and .p == $p))") | join(" · ")),
    "6. Bấm \"Plan your stay\" \($plan) (trên 100 lượt xem: \(per100($plan; $home))) – "
      + ([["hero","hero"],["header","header"],["menu","menu"],["sticky","thanh đáy"],["location","location"]]
        | map(.[0] as $p | "\(.[1]) \($w | n(.e == "plan" and .p == $p))") | join(" · ")),
    "   Bắt đầu điền form \($w | n(.e == "form_start")) · Yêu cầu nhận trong Desk \(if $desk == "" then "không đọc được" else $desk end)",
    "7. Liên hệ: " + ([["zalo","Zalo"],["call","gọi"],["whatsapp","WhatsApp"],["telegram","Telegram"],["viber","Viber"],["email","email"]]
        | map(.[0] as $e | "\(.[1]) \($w | n(.e == $e))") | join(" · ")) + "   (trên 100 lượt xem: \(per100($contact; $home)))",
    "8. Khác: Maps \($w | n(.e == "map")) · chép địa chỉ \($w | n(.e == "addr")) · Facebook \($w | n(.e == "facebook")) · đổi ngôn ngữ \($w | n(.e == "lang")) · 3 câu FAQ mở nhiều nhất: \(if $faq == "" then "chưa có" else $faq end)",
    "9. Ghi chú dữ liệu: \($note)",
    "",
    "Nhận xét (tối đa 5 dòng): DATA hoặc ORC viết khi trình.",
    "Tìm kiếm Google: xem Search Console (lượt hiển thị, lượt nhấp, từ khóa).",
    "\"Lượt\" không phải \"người\": một người tải lại trang được đếm hai lần."
  ] as $lines
| def esc: gsub("&"; "&amp;") | gsub("<"; "&lt;") | gsub(">"; "&gt;") | gsub("\""; "&quot;");
  {
    subject: $title,
    text: ($lines | join("\n") + "\n"),
    html: ("<!doctype html><html><body style=\"margin:0;padding:32px 16px;background:#F4F0E8;color:#2B2B28;font-family:'Be Vietnam Pro',Arial,Helvetica,sans-serif;font-size:14px;line-height:1.6;\">"
      + "<div style=\"max-width:720px;margin:0 auto;\">"
      + "<h1 style=\"margin:0 0 12px 0;font-family:Lora,Georgia,'Times New Roman',serif;font-weight:normal;font-size:22px;color:#2B2B28;\">\($lines[0] | esc)</h1>"
      + "<div style=\"border-top:1px solid #B08D57;margin:0 0 16px 0;\"></div>"
      + ($lines[2:] | map(if . == "" then "<div style=\"height:12px;\"></div>"
                          else "<div style=\"margin:0;white-space:pre-wrap;\">\(esc)</div>" end) | join(""))
      + "</div></body></html>")
  }
