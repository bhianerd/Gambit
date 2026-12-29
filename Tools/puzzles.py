# python-chess and zstandard. Pass the December 2026 Lichess CSV.zst as argv[1].
import chess, zstandard, csv, sys, io, json, random
groups = [[], [], []]
stream = zstandard.ZstdDecompressor().stream_reader(open(sys.argv[1],'rb'))
rows = csv.DictReader(io.TextIOWrapper(stream))
for row in rows:
    r = int(row['Rating'])
    i = (r >= 950) + (r >= 1200)
    moves = row['Moves'].split()
    if not 650 <= r <= 1500 or len(groups[i]) >= 730 or len(moves) not in [2,4,6] or int(row['Popularity']) < 85 or int(row['NbPlays']) < 150: continue
    b = chess.Board(row['FEN'])
    b.push_uci(moves[0])
    steps = []
    for j in range(1,len(moves),2):
        legal = [m.uci() for m in b.legal_moves]
        if any(len(m)>4 for m in legal): break
        board = ''.join(b.piece_at(s).symbol() if b.piece_at(s) else '.' for s in chess.SQUARES)
        answers = [moves[j]]
        if j == len(moves)-1 and 'mate' in row['Themes'].lower():
            for m in legal:
                b.push_uci(m)
                if b.is_checkmate() and m not in answers: answers.append(m)
                b.pop()
        steps.append(dict(board=board, legal=legal, answers=answers, last=moves[j-1]))
        for m in moves[j:j+2]: b.push_uci(m)
    else:
        groups[i].append(dict(id=row['PuzzleId'],rating=r,white=b.turn==chess.BLACK,steps=steps))
    if min(map(len,groups))==730: break
print(list(map(len,groups)))
assert min(map(len,groups)) == 730
rng=random.Random(42)
for g in groups: rng.shuffle(g)
json.dump(list(zip(*groups)),open('MessagesExtension/Tactics.json','w'),separators=(',',':'))
