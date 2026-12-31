#!/bin/sh
# Fetch the compiler and the hardware library into third_party/, each at the version this was made with.
set -eu
cd "$(dirname "$0")/.."

get() {   # name, repository, commit
	path="third_party/$1"
	if [ -d "$path/.git" ] && [ "$(git -C "$path" rev-parse HEAD)" = "$3" ]; then
		return
	fi
	mkdir -p "$path"
	git init -q "$path"
	git -C "$path" fetch -q --depth 1 "https://github.com/$2.git" "$3"
	git -C "$path" checkout -q FETCH_HEAD
	echo "$path: $3"
}

get oscar64 sdwfrost/oscar64 9f73d351366b5b2001326e59cbfd3e8208d72d61
get f256lib-oscar64 sdwfrost/f256lib-oscar64 17429f491d6662a8b2bdbedcb9a412b011237e76

# A fault of the compiler's library: where it divides a negative number it looks at the sign of the wrong byte.
crt=third_party/oscar64/include/crt.c
perl -0pi -e 's/(__asm divmods16.*?jsr negaccu\n\t\tbit tmp) \+ 3/$1 + 1/s' "$crt"
perl -0ne 'exit !/__asm divmods16.*?jsr negaccu\n\t\tbit tmp \+ 1\n/s' "$crt" || { echo "$crt: the fault is not where it was" >&2; exit 1; }

# Its .pgz leaves out what lies in "banks", the parts of a program that take turns at one place.  Here each one goes in too, at bank * 65536.
linker=third_party/oscar64/oscar64/Linker.cpp
grep -q "the parts that take turns" "$linker" || perl -0pi -e 's|(bool Linker::WritePgzFile.*?)(\n\t\t// Execute entry)|$1
		// the parts that take turns
		for (int b = 1; b < 64; b++)
			if (mCartridgeBankUsed[b])
			{
				int addr = mCartridgeBankStart[b], size = mCartridgeBankEnd[b] - addr;
				fputc(addr & 0xff, file); fputc((addr >> 8) & 0xff, file); fputc(b, file);
				fputc(size & 0xff, file); fputc((size >> 8) & 0xff, file); fputc(0, file);
				fwrite(mCartridge[b] + addr, 1, size, file);
			}
$2|s' "$linker"
grep -q "the parts that take turns" "$linker" || { echo "$linker: it does not look as it did" >&2; exit 1; }

# It looks for functions that call themselves along every way through the program there is.  With a compiler, where nearly everything calls
# everything, that takes hours.  Whom a function reaches at all can be told by visiting each one once, and the answer is the same.
calls=third_party/oscar64/oscar64/GlobalAnalyzer.cpp
grep -q "each one once" "$calls" || perl -0pi -e 's|(void GlobalAnalyzer::MarkRecursions\(void\)\n\{).*?\n\}\n|$1
	ExpandingArray<Declaration*>	all, seen;		// each one once
	for (int i = 0; i < mFunctions.Size(); i++)
		all.Push(mFunctions[i]);
	for (int i = 0; i < all.Size(); i++)
	{
		Declaration* root = all[i];
		seen.SetSize(0);
		seen.Push(root);
		for (int j = 0; j < seen.Size(); j++)
			for (int k = 0; k < seen[j]->mCalled.Size(); k++)
			{
				Declaration* to = seen[j]->mCalled[k];
				if (to == root)
					root->mFlags \|= DTF_FUNC_RECURSIVE;
				else if (!(to->mFlags & DTF_FUNC_ANALYZING))
				{
					to->mFlags \|= DTF_FUNC_ANALYZING;
					seen.Push(to);
				}
			}
		for (int j = 0; j < seen.Size(); j++)
		{
			seen[j]->mFlags &= ~DTF_FUNC_ANALYZING;
			if (!all.Contains(seen[j]))
				all.Push(seen[j]);
		}
	}
}
|s' "$calls"
grep -q "each one once" "$calls" || { echo "$calls: it does not look as it did" >&2; exit 1; }
# The same again where it settles in which places of the zero page the arguments go: a function that calls itself needs the most of all it reaches.
grep -q "the most of all it reaches" "$calls" || perl -0pi -e 's#(void GlobalAnalyzer::CheckFastcall\(Declaration\* procDec, bool head\)\n\{)#$1
	if ((procDec->mFlags & DTF_FUNC_RECURSIVE) && !(procDec->mBase->mFlags & DTF_FASTCALL) && procDec->mType == DT_CONST_FUNCTION && !(procDec->mValue && procDec->mValue->mType == EX_DISPATCH))
	{
		static ExpandingArray<Declaration*>	done;	// the most of all it reaches, once
		if (done.Contains(procDec))
			return;
		done.Push(procDec);
		ExpandingArray<Declaration*>	seen;
		int	most = 0, most2 = 0;
		seen.Push(procDec);
		for (int j = 0; j < seen.Size(); j++)
			for (int k = 0; k < seen[j]->mCalled.Size(); k++)
			{
				Declaration* to = seen[j]->mCalled[k];
				for (int v = 0; v < (to->mType == DT_TYPE_FUNCTION ? mVariableFunctions.Size() : 1); v++)
				{
					Declaration* cf = to;
					if (to->mType == DT_TYPE_FUNCTION)
					{
						cf = mVariableFunctions[v];
						if (!cf->mBase->IsSame(to))
							continue;
					}
					if ((cf->mFlags & DTF_FUNC_RECURSIVE) && !(cf->mBase->mFlags & DTF_FASTCALL))
					{
						if (!seen.Contains(cf))
							seen.Push(cf);
						continue;
					}
					CheckFastcall(cf, false);
					if (cf->mFlags & DTF_DYNSTACK)
						procDec->mFlags |= DTF_DYNSTACK;
					if (cf->mBase->mFastCallSize > most)
						most = cf->mBase->mFastCallSize;
					if (cf->mBase->mFastCallSize2 > most2)
						most2 = cf->mBase->mFastCallSize2;
				}
			}
		procDec->mFastCallBase = procDec->mFastCallSize = procDec->mBase->mFastCallBase = procDec->mBase->mFastCallSize = most;
		procDec->mFastCallBase2 = procDec->mFastCallSize2 = procDec->mBase->mFastCallBase2 = procDec->mBase->mFastCallSize2 = most2;
		procDec->mBase->mFlags |= DTF_STACKCALL;
		return;
	}
#s' "$calls"
grep -q "the most of all it reaches" "$calls" || { echo "$calls: it does not look as it did" >&2; exit 1; }
