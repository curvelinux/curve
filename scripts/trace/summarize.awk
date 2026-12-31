# SPDX-License-Identifier: 0BSD
#
# Awk program for summarize.sh (POSIX awk).  Run as
#   awk -v pkg=NAME -F '\t' -f summarize.awk options.txt LOG
# It reads options.txt first (space separated), then the log.

# unesc(s): undo the \\, \t and \n escapes written by the wrappers.
function unesc(s,    o, c, n) {
	o = ""
	while ((c = index(s, "\\")) > 0) {
		o = o substr(s, 1, c - 1)
		n = substr(s, c + 1, 1)
		if (n == "t")
			o = o "\t"
		else if (n == "n")
			o = o "\n"
		else if (n == "\\")
			o = o "\\"
		else
			o = o "\\" n
		s = substr(s, c + 2)
	}
	return o s
}

function emit(t, f, c) {
	if (!((t SUBSEP f) in seen_in_call)) {
		seen_in_call[t SUBSEP f] = 1
		cnt[t SUBSEP f SUBSEP c]++
	}
}

function cls(t, f) {
	if ((t SUBSEP f) in posix)
		return "P"
	return "X"
}

function form(t, f) {
	emit(t, f, cls(t, f))
}

function pseudo(t, f) {
	emit(t, f, "-")
}

# directives(t, prefix, s): record each %X directive found in s.
function directives(t, s,    c, r) {
	r = s
	while ((c = index(r, "%")) > 0) {
		r = substr(r, c + 1)
		if (substr(r, 1, 1) == "%") {
			r = substr(r, 2)
			continue
		}
		# optional flags/width/colons before the conversion letter
		match(r, /^[-_0^#:.0-9]*[A-Za-z]/)
		if (RLENGTH > 0) {
			d = substr(r, 1, RLENGTH)
			gsub(/^[-_0^#.0-9]*/, "", d)
			pseudo(t, "directive:%" d)
		}
	}
}

# features(t, s, ere): heuristics for GNU-only constructs in a program text.
function features(t, s, ere) {
	if (t == "sed") {
		if (!ere && s ~ /\\[+?|]/)
			pseudo(t, "feature:BRE \\+ \\? \\| (GNU)")
		if (s ~ /\\[bwWsS<>]/)
			pseudo(t, "feature:\\b \\w \\s \\< \\> (GNU)")
		if (s ~ /\\t/)
			pseudo(t, "feature:\\t escape (GNU)")
		if (s ~ /\\x[0-9a-fA-F]/)
			pseudo(t, "feature:\\xHH escape (GNU)")
		if (s ~ /\/[0-9gpw]*I[0-9gpw]*([;} ]|$)/)
			pseudo(t, "feature:I (case-insensitive) flag (GNU)")
		if (s ~ /[0-9]+~[0-9]+/)
			pseudo(t, "feature:first~step address (GNU)")
		if (s ~ /\\[ULul]/)
			pseudo(t, "feature:\\U \\L \\u \\l case conversion (GNU)")
		if (s ~ /w \/dev\/(stdout|stderr)/)
			pseudo(t, "feature:w /dev/stdout (GNU)")
		if (s ~ /(^|[;{])0,\//)
			pseudo(t, "feature:0,/re/ address (GNU)")
		if (s ~ /\\n/)
			pseudo(t, "feature:\\n in program text")
	} else if (t == "grep" || t == "egrep" || t == "fgrep") {
		if (!ere && s ~ /\\[+?|]/)
			pseudo(t, "feature:BRE \\+ \\? \\| (GNU)")
		if (s ~ /\\[bwWsS<>]/)
			pseudo(t, "feature:\\b \\w \\s \\< \\> (GNU)")
	} else {
		if (s ~ /(gensub|strftime|systime|mktime|asorti?|strtonum|patsplit|isarray|typeof)[ ]*\(/)
			pseudo(t, "feature:gawk function")
		if (s ~ /(^|[^A-Za-z_])(and|or|xor|lshift|rshift|compl)[ ]*\(/)
			pseudo(t, "feature:gawk bit function")
		if (s ~ /(BEGINFILE|ENDFILE|FPAT|FIELDWIDTHS|IGNORECASE|PROCINFO|ARGIND|ERRNO|RT)/)
			pseudo(t, "feature:gawk special variable/pattern")
		if (s ~ /@(include|load|namespace)/)
			pseudo(t, "feature:@include/@load (gawk)")
		if (s ~ /\|&/)
			pseudo(t, "feature:coprocess |& (gawk)")
	}
}

FNR == NR {
	if ($0 ~ /^#/ || $0 ~ /^[ \t]*$/)
		next
	n = split($0, w, " ")
	kind = w[1]
	tl = w[2]
	for (k = 3; k <= n; k++) {
		if (kind == "posix")
			posix[tl SUBSEP w[k]] = 1
		else if (kind == "arg")
			for (j = 1; j <= length(w[k]); j++)
				argl[tl SUBSEP substr(w[k], j, 1)] = 1
		else if (kind == "opt")
			for (j = 1; j <= length(w[k]); j++)
				optl[tl SUBSEP substr(w[k], j, 1)] = 1
	}
	if (kind == "word")
		for (k = 2; k <= n; k++)
			word[w[k]] = 1
	else if (kind == "old")
		for (k = 2; k <= n; k++)
			old[w[k]] = 1
	else if (kind == "nopt")
		for (k = 2; k <= n; k++)
			nopt[w[k]] = 1
	next
}

{
	delete seen_in_call
	t = $1
	n = NF
	pseudo(t, "(calls)")
	stopop = (t == "env" || t == "xargs" || t == "nice" || t == "timeout" || t == "sh" || t == "bash" || t == "dash" || t == "ksh" || t == "oksh" || t == "perl" || t == "python" || t == "python3" || t == "openssl" || t == "awk" || t == "gawk" || t == "mawk" || t == "nawk")
	isshell = (t == "sh" || t == "bash" || t == "dash" || t == "ksh" || t == "oksh")
	endopts = 0
	nop = 0
	havee = 0
	ere = (t == "egrep")
	scr = ""
	cflag = 0
	argpos = 0
	i = 3
	while (i <= n) {
		a = unesc($i)
		i++
		argpos++
		if (a == "") {
			continue
		}
		if (endopts) {
			if (t == "make" || t == "gmake") {
				# targets after -- are not interesting
			}
			continue
		}
		if (t in nopt) {
			# no options of its own: everything after "--" is an operand
			if (a == "--" && argpos == 1) {
				pseudo(t, "--")
				continue
			}
			nop++
			if (t == "printf" && nop == 1)
				directives(t, a)
			continue
		}
		if (a == "--") {
			if (!word[t])
				pseudo(t, "--")
			endopts = 1
			continue
		}
		if (a == "-" ) {
			continue
		}
		if (t == "find" || t == "xfind") {
			if (a == "-exec" || a == "-ok" || a == "-execdir" || a == "-okdir") {
				form(t, a)
				while (i <= n && unesc($i) != ";" && unesc($i) != "\\;" && unesc($i) != "+") i++
				if (i <= n && unesc($i) == "+")
					pseudo(t, "-exec ... {} +")
				i++
				continue
			}
			if (a == "-printf" || a == "-fprintf") {
				form(t, a)
				if (i <= n)
					directives(t, unesc($i))
				i++
				continue
			}
		}
		if (a ~ /^--[A-Za-z0-9]/) {
			e = index(a, "=")
			f = (e > 0) ? substr(a, 1, e - 1) : a
			form(t, f)
			if (t == "stat" && f == "--format" && e > 0)
				directives(t, substr(a, e + 1))
			if ((t == "stat") && (f == "--printf") && e > 0)
				directives(t, substr(a, e + 1))
			if (t == "sed" && (f == "--regexp-extended"))
				ere = 1
			if (t == "sed" && f == "--expression") {
				havee = 1
				scr = scr "\n" substr(a, e + 1)
			}
			if ((t == "grep" || t == "egrep" || t == "fgrep") && f == "--regexp") {
				havee = 1
				scr = scr "\n" substr(a, e + 1)
			}
			if (t == "grep" && f == "--extended-regexp")
				ere = 1
			continue
		}
		if (a ~ /^-[0-9]+$/) {
			form(t, "-NUM")
			continue
		}
		if (a ~ /^[-+][A-Za-z0-9@%?]/ ) {
			sign = substr(a, 1, 1)
			if (word[t]) {
				f = a
				e = index(f, "=")
				if (e > 0)
					f = substr(f, 1, e - 1)
				if (sign == "-" && f ~ /^-[lLIDUj][^ ]/ && length(f) > 2)
					f = substr(f, 1, 2) "<arg>"
				if (f ~ /^-W[apl],/) {
					# -Wa,OPT and -Wp,OPT,ARG: keep the first option only
					split(f, q, ",")
					f = q[1] "," q[2]
				}
				form(t, f)
				continue
			}
			rest = substr(a, 2)
			ncl = length(rest)
			for (j = 1; j <= ncl; j++) {
				c = substr(rest, j, 1)
				f = sign c
				if (sign == "+" && !isshell)
					break
				form(t, f)
				if (c == "E" || c == "r") {
					if (t == "sed" || t == "grep" || t == "egrep")
						if (c == "E" || t == "sed")
							ere = 1
				}
				if (((t SUBSEP c) in argl) || ((t SUBSEP c) in optl)) {
					val = substr(rest, j + 1)
					if (val == "" && ((t SUBSEP c) in argl) && i <= n) {
						val = unesc($i)
						i++
					}
					if (c == "e" && (t == "sed" || t == "grep" || t == "egrep" || t == "fgrep" || t == "gawk" || t == "awk")) {
						havee = 1
						scr = scr "\n" val
					}
					if (c == "f" && (t == "sed" || t == "grep" || t == "gawk" || t == "awk"))
						havee = 1
					if (t == "stat" && c == "c")
						directives(t, val)
					if (isshell && c == "c")
						cflag = 1
					break
				}
				if (isshell && c == "c")
					cflag = 1
			}
			continue
		}
		# an operand
		nop++
		if (isshell) {
			if (cflag) {
				pseudo(t, "(cmd)")
			} else {
				pseudo(t, "(script)")
				b = a
				sub(/^.*\//, "", b)
				pseudo(t, "script:" b)
			}
			break
		}
		if ((t in old) && argpos == 1 && a ~ /^[A-Za-z]+$/) {
			pseudo(t, "(old-style)")
			for (j = 1; j <= length(a); j++)
				form(t, "-" substr(a, j, 1))
			continue
		}
		if ((t == "make" || t == "gmake") && a ~ /^[A-Za-z_][A-Za-z0-9_.]*[:+?]?=/)
			pseudo(t, "VAR=value")
		if (t == "date" && a ~ /^\+/)
			directives(t, a)
		if (nop == 1 && !havee && (t == "sed" || t == "grep" || t == "egrep" || t == "fgrep" || t == "awk" || t == "gawk"))
			scr = scr "\n" a
		if (stopop)
			break
	}
	if (isshell && n == 2)
		pseudo(t, "(stdin)")
	if (scr != "")
		features(t, scr, ere)
}

END {
	for (k in cnt) {
		split(k, p, SUBSEP)
		printf "%s\t%s\t%s\t%s\t%d\n", p[1], p[2], p[3], pkg, cnt[k]
	}
}
