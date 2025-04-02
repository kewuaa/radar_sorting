import numpy as np
from matplotlib import pyplot as plt
from matplotlib.ticker import MaxNLocator


plt.subplot(121)
pri = np.tile(range(10, 50, 10), 5)
plt.gca().xaxis.set_major_locator(MaxNLocator(integer=True))
plt.ylabel("PRI(μs)")
plt.xlabel("index")
plt.scatter(range(pri.size), pri)
pri = np.tile(range(50, 10, -10), 5)
plt.subplot(122)
plt.gca().xaxis.set_major_locator(MaxNLocator(integer=True))
plt.ylabel("PRI(μs)")
plt.xlabel("index")
plt.scatter(range(pri.size), pri)
plt.savefig("doc/assets/slip_pri.svg")
plt.show()
