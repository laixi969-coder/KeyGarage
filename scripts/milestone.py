from pathlib import Path
import sys,csv,datetime
stage,build,tests,result,next_action=sys.argv[1:]
line=f'{datetime.date.today()} {stage} · {build} · {result}。下一步 {next_action}'
for name in ('STATUS','CHANGELOG','TASKS'):
 with open(name+'.md','a') as f:f.write('\n\n'+line+'\n')
Path('NEXT_ACTION.md').write_text(line+'\n')
with open('TEST_REPORT.md','a') as f:f.write('\n'+line+'\n')
p=Path('REQUIREMENTS_MATRIX.md')
p.write_text('\n'.join((row.rsplit('|',2)[0]+'|有实现，验收见 QA.csv|' if row.startswith('|'+stage+' ') and '家庭观察' not in row else row) for row in p.read_text().splitlines())+'\n')
rows=list(csv.reader(open('QA.csv')))
for row in rows[1:]:
 if row[0][1:] in tests.split(','):
  row[2:]=['部分实测',stage,'TEST_REPORT.md',build]
with open('QA.csv','w') as f:csv.writer(f,lineterminator='\n').writerows(rows)
