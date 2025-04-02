import asyncio
from functools import partial
from pathlib import Path

import pandas as pd

import reader.answer
import reader.data
from reader import PDW
from param_stat import stat


content_queue: dict[int, asyncio.Queue[str | None]] = {}


async def write_radar(radar_id: int, save_path: Path | str) -> None:
    loop = asyncio.get_running_loop()
    current_task = asyncio.current_task()
    assert current_task is not None
    print(f"{current_task.get_name()} start")
    if radar_id not in content_queue:
        raise RuntimeError("radar id not in tasks")
    #endif
    f = open(save_path, "w")
    try:
        while True:
            print(f"{current_task.get_name()}: try get content")
            content = await content_queue[radar_id].get()
            if content is None:
                break
            #endif
            print(f"{current_task.get_name()}: content getted, write it to {save_path}")
            await loop.run_in_executor(None, f.write, content)
        #endwhile
    except asyncio.CancelledError:
        print(f"{current_task.get_name()} canceled")
    finally:
        f.close()
        print(f"file {save_path} closed")
    #endtry
#enddef


async def split_data(
    data_reader: reader.data.Reader,
    answer_reader: reader.answer.Reader,
    out_dir: Path
) -> None:
    beat = 0
    loop = asyncio.get_running_loop()
    while beat < 10:
        beat += 1
        print("reading answer")
        # answer = answer_reader.read()
        answer = await loop.run_in_executor(None, answer_reader.read)
        if answer is None:
            break
        #endif
        count = sum(edw.used_pdw_count for edw in answer)
        print(f"reading {count} data")
        # data = data_reader.read(n=count)
        data = await loop.run_in_executor(None, partial(data_reader.read, n=count))
        data.set_index("ID", drop=False, inplace=True)
        for edw in answer:
            part: pd.DataFrame = data.loc[edw.used_pdw_id]
            stat(part)
            string = "\n".join([",".join(str(v) for v in row) for row in part.to_numpy()])
            if edw.id not in content_queue:
                dest_dir = out_dir / str(edw.id)
                if not dest_dir.exists():
                    dest_dir.mkdir(parents=True, exist_ok=True)
                #endif
                print(f"radar {edw.id} not in content_queue, create it")
                content_queue[edw.id] = asyncio.Queue()
                headers = ",".join(data.columns.tolist())
                await content_queue[edw.id].put(headers + "\n" + string + "\n")
                task = asyncio.create_task(write_radar(edw.id, dest_dir / "data.txt"))
                print(f"create {task.get_name()}")
            else:
                await content_queue[edw.id].put(string + "\n")
            #endif
            print(f"add content to content_queue[{edw.id}]")
        #endfor
        print(f"========================================BEAT {beat} done===========================================")
        await asyncio.sleep(0)
    #endwhile
    for v in content_queue.values():
        await v.put(None)
    #endfor
#enddef


def parse_line(line: str) -> PDW:
    toa, id, doa, rf, pw, pa, *_ = [float(v) for v in line.split()]
    return PDW(int(id), toa, doa, rf, pw, pa)
#enddef


async def main(data_path: str | Path, answer_path: str | Path) -> None:
    data_path = Path(data_path)
    answer_reader = reader.answer.Reader(answer_path)
    data_reader = reader.data.Reader(
        data_path,
        parse_line,
        skip_first_line=True
    )
    out_dir = data_path.parent / (data_path.stem + "_10beat")
    current_task = asyncio.current_task()
    assert current_task is not None
    try:
        await split_data(data_reader, answer_reader, out_dir)
    except BaseException as e:
        print("exception occured, cancel all tasks before exists")
        for task in asyncio.all_tasks():
            if task is not current_task:
                task.cancel()
            #endif
        #endfor
        raise e
    else:
        for task in asyncio.all_tasks():
            if task is not current_task:
                await task
            #endif
        #endfor
    #endtry
#enddef


if __name__ == "__main__":
    data_no = 1
    data_path = f"data/PC_Competition_Data_{data_no}.txt"
    answer_path = f"data/ANSWER/PC_Competition_Data_{data_no}.RadarAnswer"
    loop = asyncio.new_event_loop()
    asyncio.set_event_loop(loop)
    loop.run_until_complete(main(data_path, answer_path))
#endif
