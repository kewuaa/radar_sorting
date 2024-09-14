import sys
import re
import os


def process_line(line: str) -> str:
    pattern = r"aligned_alloc"
    pos = line.find(pattern)
    if pos >= 0:
        cur = pos + len(pattern)
        flag = 0
        in_left = True
        left = ''
        right = ''
        while cur < len(line):
            if line[cur] == "(":
                flag += 1
                if flag == 1:
                    cur += 1
                    continue
                #endif
            elif line[cur] == ")":
                flag -= 1
                if flag == 0:
                    break
                #endif
            elif line[cur] == "," and flag == 1:
                in_left = False
                cur += 1
                continue
            #endif
            if in_left:
                left += line[cur]
            else:
                right += line[cur]
            #endif
            cur += 1
        #endwhile
        end = cur + 1
        line = line[:pos] + "_aligned_malloc" + f"({right.lstrip()}, {left.rstrip()})" + line[end:]
    #endif
    line = re.sub(
        r"free\((.+)\)",
        lambda match:
            f"_aligned_free({match.group(1)})",
        line
    )
    return line
#enddef


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise RuntimeError("no enough arguments")
    #endif
    path = sys.argv[1]
    with open(path, "r") as f:
        content = "\n".join(process_line(line.rstrip()) for line in f)
    #endwith
    with open(path, "w") as f:
        f.write(content)
    #endwith
#endif
