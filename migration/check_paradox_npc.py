"""Portable Paradox NPC dialogue and per-player topic regressions, no engine/DB."""
from pathlib import Path
import argparse
from lupa import LuaRuntime

def test(root, generated=None):
    for npc,prereq,award,first,second in (
        ('Zoltan',6664,6665,'yenny the gentle','crunors caress'),
        ('Padreia',6665,6666,"crunor's caress",'footnote')):
        template=(root/'migration/lua'/(npc.lower()+'_paradox.lua')).read_text()
        if generated:
            expected='-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'+template.rstrip()+'\n'
            assert (generated/'data/npc/scripts/angelion'/(npc+'.lua')).read_text()==expected
        lua=LuaRuntime()
        lua.execute(r'''
        CALLBACK_CREATURE_SAY=3;CALLBACK_MESSAGE_DEFAULT=7;CALLBACK_GREET=5;CALLBACK_ONRELEASEFOCUS=19
        callbacks={};actors={};messages={};keywordBindings={}
        Angelion18={environment=function()return _G end}
        KeywordHandler={new=function() return {addKeyword=function(self,words,fn,params)
            local n={addChildKeyword=function(self,w,f,p) self[w[1]]=f end};keywordBindings[words[1]]=n;return n
        end} end}
        StdModule={say=function()end};FocusModule={new=function()return{}end}
        NpcSystem={parseParameters=function()end}
        NpcHandler={new=function()return {
          isFocused=function(self,cid)return actors[cid] and actors[cid].focus end,
          say=function(self,msg,cid)messages[#messages+1]={cid,msg}end,
          setCallback=function(self,id,fn)callbacks[id]=fn end,addModule=function()end,
          onCreatureDisappear=function()end,onCreatureAppear=function()end,onCreatureSay=function()end,onThink=function()end
        }end}
        msgcontains=function(msg,needle)return msg==needle end
        getPlayerStorageValue=function(cid,k)return actors[cid].flags[k] or -1 end
        setPlayerStorageValue=function(cid,k,v)actors[cid].flags[k]=v end
        function setup(cid,seed)
          actors[cid]={focus=true,flags={}}
          if seed then actors[cid].flags[prereq]=1 end
          callbacks[CALLBACK_GREET](cid)
        end
        function send(cid,msg)return callbacks[CALLBACK_MESSAGE_DEFAULT](cid,4,msg)end
        function check(cid,expected)assert(getPlayerStorageValue(cid,award)==expected)end
        ''')
        for key,val in [('prereq',prereq),('award',award),('firstWord',first),('secondWord',second)]:
            lua.globals()[key]=val
        lua.execute(template)
        lua.execute(r'''
        -- Same eligible actor genuine chain, no silent prereq grant.
        setup(92,true);send(92,secondWord);check(92,-1);send(92,firstWord);check(92,-1)
        send(92,secondWord);check(92,1);assert(getPlayerStorageValue(92,prereq)==1)
        -- Two actors focused: B ineligible cannot steal A's pending topic.
        setup(92,true);setup(93,false);send(92,firstWord);send(93,secondWord);check(93,-1)
        send(92,secondWord);check(92,1);assert(getPlayerStorageValue(93,prereq)==-1)
        -- Both eligible, B still needs its own first word.
        setup(92,true);setup(93,true);send(92,firstWord);send(93,secondWord);check(93,-1)
        send(93,firstWord);send(92,secondWord);check(92,1);send(93,secondWord);check(93,1)
        -- Real prerequisite rechecked at final word, even if initial topic existed.
        setup(92,true);send(92,firstWord);actors[92].flags[prereq]=nil;send(92,secondWord);check(92,-1)
        for _,word in ipairs({"no","bye"}) do
          setup(92,true);send(92,firstWord);send(92,word);send(92,secondWord);check(92,-1)
        end
        for _,callback in ipairs({CALLBACK_GREET,CALLBACK_ONRELEASEFOCUS}) do
          setup(92,true);send(92,firstWord);callbacks[callback](92);send(92,secondWord);check(92,-1)
        end
        setup(92,true);send(92,firstWord);onCreatureDisappear(92);send(92,secondWord);check(92,-1)
        setup(92,true);send(92,firstWord);actors[92].focus=false;assert(not send(92,secondWord));check(92,-1)
        -- Clearing B's topic cannot clear A's pending topic.
        setup(92,true);setup(93,true);send(92,firstWord);send(93,firstWord);callbacks[CALLBACK_ONRELEASEFOCUS](93)
        send(92,secondWord);check(92,1);send(93,secondWord);check(93,-1)
        ''')
        if npc=='Zoltan':
            lua.execute('assert(keywordBindings["mage hat"].yes==MageSecond and keywordBindings.addon.yes==MageSecond)')
        print(npc+': legitimate progression, two-player isolation, prerequisite recheck, no/bye/greet/release/disappear/focus guards PASS')

if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('generated',nargs='?',type=Path);ns=ap.parse_args()
    test(Path(__file__).resolve().parents[1],ns.generated)
