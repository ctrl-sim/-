# -*- coding: utf-8 -*-
import re
p = r'E:\复杂工况下高速公路光储协调智能安全照明调控系统\竞赛成果包\06_技术报告\output\r1\stage2\formatted-技术报告.html'
s = open(p, encoding='utf-8').read()

# 用 python 三引号避免 shell 转义破坏引号
root = '''<style>
:root{
  --ff-song: "SimSun", "宋体", serif;
  --ff-hei: "SimHei", "黑体", sans-serif;
  --fs-9: 9pt; --fs-10: 10pt; --fs-11: 11pt; --fs-12: 12pt; --fs-13: 13pt;
  --fs-15: 15pt; --fs-17: 17pt; --fs-20: 20pt; --fs-22: 22pt; --fs-30: 30pt;
  --c-primary: #12324f; --c-accent: #2c6a8f; --c-ink: #1a1a1a;
}
'''
s = s.replace('<style>', root, 1)

# 修好被破坏的 root 定义（若已存在旧坏块，先删）
s = s.replace('--ff-song:/SimSun/,/宋体/,serif;', '')
s = s.replace('--ff-hei:/SimHei/,/黑体/,sans-serif;', '')

# 变量化 style 块与 inline 中的所有字体族、字号
s = s.replace('font-family:"SimHei"', 'font-family:var(--ff-hei)')
s = s.replace('font-family:SimHei', 'font-family:var(--ff-hei)')
s = s.replace('font-family:"SimSun"', 'font-family:var(--ff-song)')
s = s.replace('font-family:SimSun', 'font-family:var(--ff-song)')

def fs_repl(m):
    v = m.group(1).replace('.', '')
    return 'font-size:var(--fs-' + v + ')'
s = re.sub(r'font-size:\s*(10\.5|9|10|11|12|13|15|17|20|22|30)pt', fs_repl, s)

# 恢复 root 定义中被变量化的值
for k, v in [('9','fs-9'),('10','fs-10'),('11','fs-11'),('12','fs-12'),
             ('13','fs-13'),('15','fs-15'),('17','fs-17'),('20','fs-20'),
             ('22','fs-22'),('30','fs-30')]:
    s = s.replace('--' + v + ':var(--' + v + ');', '--' + v + ':' + k + 'pt;')

s = s.replace('color:#12324f', 'color:var(--c-primary)')
s = s.replace('color:#2c6a8f', 'color:var(--c-accent)')

open(p, 'w', encoding='utf-8').write(s)
print('OK len=', len(s))
print(s[:600])
