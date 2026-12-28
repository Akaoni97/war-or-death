"""Lo zaino da raccogliere (carte/zaino.gd), con gli attrezzi di sdf.py. Color sabbia: quelli che i soldati hanno gia sono verdi, questo si deve distinguere.
Uso: python zaino.py   poi bin2res.gd. In piedi sulla sua base, la parte che va contro la schiena guarda -z."""
import os
os.makedirs("out",exist_ok=True)
from sdf import *
from props import L,DARK
SABBIA=(.66,.50,.28);SCURO=(.44,.32,.17);CINGHIA=(.20,.17,.12);COPERTA=(.34,.40,.24);OTT=(.70,.50,.18);ARAN=(.95,.40,.05)
def zaino(s):
    # il sacco, piu largo in basso, e il cappuccio che lo chiude
    s.a(U(box((0,.190,0),(.165,.180,.098),.055),box((0,.105,.012),(.172,.095,.100),.050),k=.05),SABBIA,.92,w=.9)
    s.a(U(box((0,.372,.004),(.168,.036,.106),.030),box((0,.330,.100),(.120,.050,.012),.010),k=.03),SCURO,.92,w=.9)
    # le tasche: una grande davanti, due ai lati
    s.a(U(box((0,.150,.118),(.108,.082,.038),.024),k=.01),SABBIA,.92,w=.9);s.a(box((0,.226,.122),(.112,.022,.040),.014),SCURO,.92)
    for x in(.188,-.188):
        s.a(box((x,.150,.0),(.034,.088,.064),.024),SABBIA,.92,w=.9);s.a(box((x,.232,.0),(.037,.018,.067),.012),SCURO,.92)
    # cinghie e fibbie
    s.a(U(*[box((x,.235,.110),(.013,.170,.008),.004) for x in(.072,-.072)],*[box((x,.402,.0),(.013,.008,.112),.004) for x in(.072,-.072)]),CINGHIA,.8,h=.006)
    s.a(U(*[box((x,.292,.124),(.020,.014,.008),.004) for x in(.072,-.072)],*[box((x,.205,.168),(.016,.012,.006),.003) for x in(.055,-.055)]),OTT,.35,.8,h=.005)
    s.a(U(*[box((x,.196,.160),(.010,.050,.006),.003) for x in(.055,-.055)]),CINGHIA,.8,h=.005)
    # gli spallacci, contro la schiena
    s.a(U(*[cap((x,.345,-.104),(x*1.25,.085,-.112),.017) for x in(.078,-.078)],tor((0,.392,-.085),(0,0,1),.030,.008)),CINGHIA,.85,h=.008)
    # la coperta arrotolata, legata sopra, e una targhetta arancio che si vede da lontano
    s.a(U(cyl((-.185,.452,.005),(.185,.452,.005),.056,.020)),COPERTA,.95,w=.9);s.a(U(*[tor((x,.452,.005),(1,0,0),.057,.008) for x in(.072,-.072)]),CINGHIA,.8,h=.006)
    s.a(U(*[tor((x,.452,.005),(1,0,0),r,.0035) for x in(.186,-.186) for r in(.020,.038)]),SCURO,.9,h=.005)
    s.a(box((0,.155,.158),(.036,.022,.004),.003),ARAN,.6,h=.005)
if __name__=='__main__': s=L();zaino(s);build(s,{'m':4200},1.,'p_zaino')
