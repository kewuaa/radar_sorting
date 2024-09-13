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
    new = re.sub('aligned_alloc', '_aligned_malloc', content)
    with open(path, "w") as f:
        f.write(new)
    #endwith
#endif
