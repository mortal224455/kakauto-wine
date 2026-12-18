#!/bin/sh
# Wine 안에서 .NET(GDI+)이 글꼴을 실제로 찾는지 확인한다. (.NET 4.8 의 csc.exe 로 작은 테스트를 컴파일·실행)
# 사용: (Dockhand 에서 kakauto-wine 스택을 먼저 중지)  sudo sh -c "$(curl -fsSL <이 파일의 raw 주소>)"
VOL="${VOL:-$(docker volume ls -q | grep wineprefix | head -n 1)}"
T="$(mktemp /tmp/fonttest.XXXXXX)"
trap 'rm -f "$T"' EXIT
cat > "$T" <<'CS'
using System;
using System.Drawing;
using System.IO;
using System.Text;

class FontTest
{
    static string E(string s)
    {
        if (s == null) return "(null)";
        var sb = new StringBuilder();
        foreach (char c in s)
        {
            if (c < 128) sb.Append(c);
            else sb.Append("\\u" + ((int)c).ToString("X4"));
        }
        return sb.ToString();
    }

    static void Main()
    {
        var o = new StringBuilder();
        o.AppendLine("OS=" + Environment.OSVersion + " CLR=" + Environment.Version);
        FontFamily[] fams = FontFamily.Families;
        o.AppendLine("FAMILIES count=" + fams.Length);
        foreach (FontFamily f in fams) o.AppendLine("FAM: " + E(f.Name));

        string[] names = {
            "\uB9D1\uC740 \uACE0\uB515",   // 맑은 고딕
            "Malgun Gothic",
            "\uAD74\uB9BC",                // 굴림
            "Consolas", "Tahoma", "Segoe UI", "?"
        };
        foreach (string n in names)
        {
            try { using (Font f = new Font(n, 9f)) o.AppendLine("OK   : " + E(n) + " -> " + E(f.Name)); }
            catch (Exception e) { o.AppendLine("FAIL : " + E(n) + " : " + E(e.Message)); }
        }

        try { o.AppendLine("SystemFonts.DefaultFont=" + E(SystemFonts.DefaultFont.Name)); } catch (Exception e) { o.AppendLine("DefaultFont ERR " + E(e.Message)); }
        try { o.AppendLine("SystemFonts.MessageBoxFont=" + E(SystemFonts.MessageBoxFont.Name)); } catch (Exception e) { o.AppendLine("MessageBoxFont ERR " + E(e.Message)); }
        try { o.AppendLine("SystemFonts.CaptionFont=" + E(SystemFonts.CaptionFont.Name)); } catch (Exception e) { o.AppendLine("CaptionFont ERR " + E(e.Message)); }
        try { o.AppendLine("SystemFonts.MenuFont=" + E(SystemFonts.MenuFont.Name)); } catch (Exception e) { o.AppendLine("MenuFont ERR " + E(e.Message)); }
        try { o.AppendLine("SystemFonts.StatusFont=" + E(SystemFonts.StatusFont.Name)); } catch (Exception e) { o.AppendLine("StatusFont ERR " + E(e.Message)); }

        File.WriteAllText(@"C:\fonttest_out.txt", o.ToString());
    }
}
CS
chmod 644 "$T"
echo "wine volume: $VOL"
docker run --rm -i --network host --shm-size 1g -v "$VOL":/wine -v "$T":/tmp/fonttest.cs:ro --entrypoint bash kakauto-wine:local -s <<'INNER'
CSC=/wine/drive_c/windows/Microsoft.NET/Framework/v4.0.30319/csc.exe
[ -f "$CSC" ] || { echo "csc.exe 없음 -> .NET 4.8 설치가 안 된 프리픽스입니다"; ls /wine/drive_c/windows/Microsoft.NET/Framework 2>&1; exit 0; }
Xvfb :0 -screen 0 1280x800x24 >/dev/null 2>&1 &
sleep 2
rm -f /wine/drive_c/fonttest_out.txt
echo "== 컴파일"
timeout 150 wine "$CSC" /nologo /out:C:\\fonttest.exe /reference:System.Drawing.dll 'Z:\tmp\fonttest.cs' 2>&1 | tail -15
echo "== 실행"
timeout 100 wine C:\\fonttest.exe 2>&1 | tail -15
echo "== 결과"
cat /wine/drive_c/fonttest_out.txt 2>&1 || echo "(결과 파일 없음)"
rm -f /wine/drive_c/fonttest.exe /wine/drive_c/fonttest_out.txt
INNER
