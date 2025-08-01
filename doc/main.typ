#import "template.typ": paper

#show: paper.with(
  title: [雷达信号分选技术研究报告],
  toc: true,
  bib: "ref.bib"
)


#include "chapter1.typ"
#include "chapter2.typ"
#include "chapter3.typ"
#include "chapter4.typ"
#include "chapter5.typ"

= 总结

本算法结合了无监督学习的方法和传统的雷达信号分选的方法，并且在传统
分选的算法上进行结合和改进，得到了基于脉冲关联的方法。同时，提出了
预分选的方法，根据已有的雷达数据库，对新的雷达脉冲进行预分选，利用
了相同雷达的脉冲之间的相似性，保持准确率的同时也减少了分选的计算量，
大大提升了分选的实时性。

本算法还提供了一系列可供修改的配置参数，方便适应各种场景下的分选，
经过前文提到的算法性能报告，可以知道算法可以在DOA标准差为4$degree$,
PRI标准差为0.25$mu$s, RF标准差2MHz, PW标准差为0.2$mu$s的情况下仍然
保持不错的表现，并且能在0.013ms内处理完100ms的雷达脉冲信号,有很好的实时性。

但是，配置参数虽然可以灵活修改，但是同时也意味着算法还不够智能，需要
人为进行调教，才能让算法得到最好的表现。
