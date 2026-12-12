import std;
import transfer_webdav from "..";
import net;

fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    for i in 64 { var text = str("<D:multistatus>"); for j in i % 8 { text.append("<D:href>/x</D:href>"); } text.append("</D:multistatus>");
        var out: u8[>..] = []; let ok = transfer_webdav::hrefs(text, i / 8, out); law(i, i % 8 <= i / 8, ok, if ok { out.len == 3 * (i % 8) } else { out.len == 0 }); }
}
