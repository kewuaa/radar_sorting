= 雷达五参数PDW介绍 <PDW_introduce>

雷达侦察系统接收到脉冲信号后，参数检测与测量模块首先对脉冲的到达时间(Time of Arrival,TOA)，载波频
率(Radio Frequency,RF)，脉冲宽度(Pulse Width,PW)，脉冲幅度(Pulse Amplitude,PA)以及到达方向(Direction of Arrival,DOA)
等主要参数进行测量。上述的TOA,RF,PW,PA和DOA是脉冲描述字(Pulse Descriptive Word,PDW)最典型的5个瞬时参
数，即经测量可直接获得的参数。除了瞬时参数，经多次测量或通过计算可得到的参数为二次参数，最主要的
代表是脉冲重复间隔(Pulse Repetitive Interval,PRI)。无论是瞬时参数，还是二次参数，它们的本质都属于脉间调制特征，
PDW各参数的物理意义如@pdw_diagram 所示。经典的雷达辐射源分选就是基于这些脉间调制特征展开的。

#figure(image("assets/pdw_diagram.jpg"), caption: [脉冲描述字各参数意义]) <pdw_diagram>

== 到达角度(TOA)

到达角是指目标雷达所在位置与雷达侦察机之间的相对角度，其中包括方位
角和俯仰角。现代侦察机可观测角度覆盖 $0°~360°$，精度可达 $0.3°~2°$。在相
对较短的时间内，DOA 值不会发生很大的变化。因此 DOA 参数是具有稳定性和
准确性的，因此可以作为一个可靠的参数用于预分选当中。

== 载频(RF)

载频是雷达的固有特征，它因雷达工作模式的不同而具有不同的变化规律，如
频率固定、频率捷变、频率跳变以及频率分集。现代侦察机可侦察的频率的范围可
达 $0.5~40$GHz，绝大多数的雷达工作频率均能包含，并且某些测频接收机的精度高
达 $0.75$ GHz，因此 RF 也可以用于预分选中。

+ 固定载频信号
  $ f_t = f_0 + f(n) $
  其中$f_0$为中心频率，$f(n)$为随机噪声。
  #figure(image("assets/fixed_rf.svg"), caption: [固定载频信号, $f_0 = 1000$])

+ 捷变载频信号

  频率捷变是一种雷达抗干扰技术，通过快速改变雷达载频，使得频率不保持一
  个值，能够有效对抗一些针对特定频率进行干扰的技术。

  变化模型:
  // + 伪随机捷变频
  //   $ f_i = f_0 + B(2*"rand"(0, 1)-1) $
  //   #figure(image("assets/slip_rf_rand.svg"), caption: [伪随机捷变频, $f_0 = 1000$, $B = 10$])
  #[
    #set enum(numbering: "(a)")
    + 频率步进
      $ f_i = f_0 + i Delta f $
      #figure(image("assets/slip_rf_step.svg"), caption: [频率步进, $f_0 = 1000$, $Delta f = 10$])
    + 正弦捷变频
      $ f_i = f_0 + (B/2)sin(2 pi f_m (i-1) T_r) $
      #figure(image("assets/slip_rf_sin.svg"), caption: [正弦捷变频, $f_0 = 1000$, $B = 10$])
  ]

  其中$f_0$为中心频率，$B$为最大频率捷变带宽，$Delta f$为频率步进量。

+ 跳变频率信号

  频率跳变是指，先利用调频合成器随机产生一组载频，随后再在这组载频中随
  机选取频率进行信号发射，由于跳变的随机性，其抗干扰的能力更为突出。假设合
  成了 k 个工作频率点，即$"RF"(i) = {"RF"(1), "RF"(2), "RF"(3)..."RF"(k)}$ ，
  那么跳频雷达信号模型为：
  $ "RF"_i = "rand"({"RF"(1), "RF"(2), "RF"(3)..."RF"(k)}),#h(1em)i = 1, 2, 3...k $
  其中$k$为跳频数，$"RF"(i)$为第$i$个跳频工作频率。
  #figure(image("assets/random_rf.svg"), caption: [跳变频率信号, $"RF" = {500, 1000, 1500, 2000}$])

+ 组变频率信号

  频率组变，#quote([组])指的是载频以组的形式出现，在捷变或者跳变的基础上，每个载频有效值都
  按组出现，即每个载频有效值出现$n$次，然后在切换到下一个载频，$n$就为组的大小。
  #figure(image("assets/group_rf.svg"), caption: [组变频率信号，$n = 5$])

== 脉宽(PW)

脉宽是指雷达脉冲信号从开始直至结束的时间宽度，脉宽的取值范围为$0.05 mu s ~ 500 mu s$。
PW 具有固定、小抖动、捷变的形式，整体变化范围不大，因此也具有较好的聚敛性和稳定性，
因此也可作为预分选参数之一。

== 到达时间(TOA)

达到时间又称前沿时间，是指雷达脉冲信号被侦察机接收到的起始时间，是一
个很重要的参数，但不常直接用于信号主分选中，而是在 TOA 的基础上探究 PRI
规律以达到分选的目的。

== 脉冲幅度(PA)

脉冲幅度是指到达信号的电压电平，它与外部的很多因素有关，不是雷达自身
固有的参数。接收机接收到的脉冲幅度信号有着随时间调制的特点，因此在主分选
中可以将 PA 参数联合 TOA 进行共同分选。脉冲幅度的数学公式如@PA，设雷
达信号功率为$P_t$ ，天线增益为$G_t$ ，侦察机与雷达之间的距离为$R$，电波大气传播损
耗为$L$，则脉冲幅度可以表示为：
$ "PA" = 10 lg((P_t G_t F(theta)) / ((4 pi R)^2G_t^2L)) $ <PA>
式中$F(theta)$为归一化后的天线方向图函数，可能的近似数学模型如下：
+ 余弦函数
  $ F(theta) approx "cosn"(theta) approx cos(k(theta/theta_0.5)) $
+ 高斯函数
  $ F(theta) approx exp[-(theta/alpha)^2] approx exp[-k(theta/theta_0.5)^2] $
+ 辛克函数
  $ F(theta) approx (sin b theta)/(b theta) approx sin(k theta/theta_0)/(k theta/theta_0) $
式中$theta$为雷达侦察平台与雷达波束轴线的夹角，$theta_0.5$ 为半功率波束长度，$k$为比例常数。

== 脉冲重复间隔(PRI)

脉冲重复间隔通常都不是固定不变的，通常存在一定变化规律，表现出一定的周期性和聚集性，
不同雷达的PRI一般有不同的变化规律，通过PRI对雷达信号进行分选其实就是对有规律变化的
时间信号的混合信号分离。

$ "PRI"_i = "TOA"_i - "TOA"_(i-1),#h(1em)i = 2, 3...n $

=== 固定PRI

固定PRI即相邻的TOA的差值固定为一常数$C$。
$ "PRI" = C $
固定PRI序列图如下所示。
#figure(
  image("assets/fixed_pri.svg"),
  caption: [固定PRI序列，$C = 10$]
)

=== 滑变PRI

滑变 PRI 的构成：先以一个 PRI 值为基准，在这个值的基础上逐步增加（或
减少）固定的量，达到最大（或最小）值时，再从基准 PRI 开始重复之前的变化。

单调递增滑变 PRI 的数学模型为：
$ "PRI"_i = cases(
  "PRI"_(i-1)+k #h(1em) &"PRI"_(i-1)+k <= "PRI"_(max),
  "PRI"_(min)   #h(1em) &"PRI"_(i-1)+k > "PRI"_(max)
) $
单调递减滑变 PRI 的数学模型为：
$ "PRI"_i = cases(
  "PRI"_(i-1)-k #h(1em) &"PRI"_(i-1)-k >= "PRI"_(min),
  "PRI"_(max)   #h(1em) &"PRI"_(i-1)-k < "PRI"_(min)
) $
滑变PRI序列图如下所示。
#figure(
  image("assets/slip_pri.svg"),
  caption: [滑变PRI序列，上为单调递增模型，下为单调递减模型。]
)

=== 参差PRI <uneven_pri>

参差 PRI 是指该雷达信号中的 PRI 值含有$k$个不同的 PRI 值${"PRI"_1, "PRI"_2..."PRI"_k}$，
并且按照固定的顺序出现，参差 PRI 具体表达式如下：
$ "PRI"(i) = "PRI"_k,#h(1em)k = i mod k $
雷达按照顺序周期发射，里面的每个PRI值称为子周期，一组循环过程称为帧周期。

参差PRI序列图如下所示。
#figure(
  image("assets/uneven_pri.svg"),
  caption: [参差PRI序列，PRI为${10, 30, 20}$]
)


=== 组变PRI

组变 PRI 和参差 PRI 类似，雷达信号中的 PRI 值含有$k$各不同的 PRI 值${"PRI"_1, "PRI"_2..."PRI"_k}$，
同样按照固定的顺序出现，区别在于每个 PRI 值会重复出现$n$次，组变 PRI 具体表达式如下：
$ "PRI"(i) = "PRI"_k,#h(1em)k = (i mod (k*n)) mod k $
组变PRI序列图如下所示。
#figure(
  image("assets/group_pri.svg"),
  caption: [组变PRI序列，PRI为${10, 30, 20}, n = 5$]
)

=== 抖动PRI

抖动 PRI 是指 PRI 值围绕着一个中心基准值$C$上下波动，抖动模型如下：
$ "PRI"_i = C + delta_i $
式中$C$是中心基准值，$delta_i$为对应的变化量，$delta_i in [-phi.alt, phi.alt]$，
抖动率为$phi.alt/C$。一般来说，抖动率在$5%~15%$之间，抖动PRI序列如图所示。
#figure(
  image("assets/jitter_pri.svg"),
  caption: [抖动PRI序列，$C=10$, 抖动率$10%$]
)

== 雷达脉冲参数分析

*TODO*

