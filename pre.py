import sys
import re


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise RuntimeError("no enough arguments")
    #endif
    path = sys.argv[1]
    with open(path, "r") as f:
        content = f.read()
    #endwith
    new = re.sub(
        r"aligned_alloc\((.+),\s?(.+)\)",
        lambda match: f"_aligned_malloc({match.group(2)}, {match.group(1)})",
        content
    )
    new = re.sub(
        r"free\((.+)\)",
        lambda match: f"_aligned_free({match.group(1)})",
        new
    )
    with open(path, "w") as f:
        f.write(new)
    #endwith
#endif
