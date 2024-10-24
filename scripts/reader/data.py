from typing import Callable, Iterator
from dataclasses import dataclass

import pandas as pd
from pathlib import Path


@dataclass(order=False, eq=False)
class PDW:
    """ pulse decription word."""

    id: int
    toa: float
    doa: float
    rf: float
    pw: float
    pa: float

    @staticmethod
    def names() -> list[str]:
        return ["ID", "TOA", "DOA", "RF", "PW", "PA"]
    #enddef

    def values(self) -> list[int|float]:
        return [self.id, self.toa, self.doa, self.rf, self.pw, self.pa]
    #enddef

    def __iter__(self) -> Iterator[tuple[str, int|float]]:
        return zip(
            self.names(),
            self.values()
        )
    #enddef
#endclass


class Reader:
    """ data reader."""

    def __init__(
        self,
        data_path: str | Path,
        parse_line: Callable[[str], PDW],
        *,
        duration_once: float | None = None,
        skip_first_line: bool,
    ) -> None:
        if not Path(data_path).exists():
            raise RuntimeError("invalid data path")
        #endif
        self._file = open(data_path, "rb")
        self._iter = iter(self._file)
        self._duration = duration_once
        if skip_first_line:
            next(self._iter)
        #endif
        self._parse_line = parse_line
        self._cache_pdw = parse_line(next(self._iter).decode())
        self._start_toa = self._cache_pdw.toa
    #enddef

    def skip(
        self, *,
        duration: float | None = None,
        n: int | None = None
    ) -> None:
        if duration is not None:
            self._start_toa += duration
            end = self._start_toa
            def work() -> None:
                line = next(self._iter)
                pdw = self._parse_line(line.decode())
                if pdw.toa > end:
                    self._cache_pdw = pdw
                    raise StopIteration
                #endif
            #enddef
        elif n is not None:
            count = 0
            def work() -> None:
                nonlocal count
                next(self._iter)
                count += 1
                if count >= n:
                    raise StopIteration
                #endif
            #enddef
        else:
            raise RuntimeError("at least one of duration and n should be passed")
        #endif

        while True:
            try:
                work()
            except StopIteration:
                break
            #endtry
        #endwhile
    #enddef

    def read(
        self, *,
        duration: float | None = None,
        n: int | None = None
    ) -> pd.DataFrame:
        data = {name: [] for name in PDW.names()}
        if n is not None:
            count = 0
            def work() -> None:
                nonlocal count
                line = next(self._iter)
                pdw = self._parse_line(line.decode())
                for name, value in pdw:
                    data[name].append(value)
                #endfor
                count += 1
                if count >= n:
                    raise StopIteration
                #endif
            #enddef
        else:
            duration = duration or self._duration
            if duration is None:
                raise RuntimeError("default duration not set yet")
            #endif
            self._start_toa += duration
            end = self._start_toa
            def work() -> None:
                line = next(self._iter)
                pdw = self._parse_line(line.decode())
                if pdw.toa > end:
                    self._cache_pdw = pdw
                    raise StopIteration
                #endif
                for name, value in pdw:
                    data[name].append(value)
                #endfor
            #enddef
        #endif

        if self._cache_pdw is not None:
            for name, value in self._cache_pdw:
                data[name].append(value)
            #endfor
        #endif
        while True:
            try:
                work()
            except StopIteration:
                break
            #endtry
        #endwhile
        return pd.DataFrame(data)
    #enddef

    def read_to_end(self) -> pd.DataFrame:
        data = pd.DataFrame([self._parse_line(line.decode()).values() for line in self._iter])
        data.columns = PDW.names()
        return data
    #enddef

    def __del__(self) -> None:
        if hasattr(self, "_file") and not self._file.closed:
            self._file.close()
        #endif
    #enddef
#endclass


if __name__ == "__main__":
    def parse_line(line: str) -> PDW:
        toa, id, doa, rf, pw, pa, *_ = [float(v) for v in line.split()]
        return PDW(int(id), toa, doa, rf, pw, pa)
    #enddef
    reader = Reader(
        "data/PC_Competition_Data_1.txt",
        parse_line,
        duration_once=1e8,
        skip_first_line=True
    )
    pdw = reader.read()
    assert pdw is not None
#endif
