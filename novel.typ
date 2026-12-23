// 🥰 ソースを改訂・再配布する方へのお願いです。以下の著作権・ライセンス表示を削除しないでください。
//
// --- ここから ---
//
// SPDX-License-Identifier: Apache-2.0
//
// Copyright 2026 遊澤 藍 (Yuzawa AI)
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
//
// --- ここまで ---

// 小説用 Typst テンプレート（創元風クラシカル文庫 CeTZ 表紙・Apache License 2.0 改訂対応）
// templates/novel.typ
#import "@preview/cetz:0.3.4"

// 内部状態：文書全体のルビをカッコ（インライン）表記にするか
#let _inline-ruby-state = state("novel-inline-ruby", false)

// 内部ヘルパー：ルビの描画本体（本文の #ruby および巻末レポート抜粋で共通利用）
#let _render-ruby-visual(base, rb, inline: auto, open: "（", close: "）") = context {
  let is-inline = if inline == auto {
    _inline-ruby-state.get()
  } else {
    inline
  }
  if is-inline {
    [#base#open#rb#close]
  } else {
    box({
      // box の上端から 0.1em 下がった位置（＝box の内側）にルビを配置
      place(top + center, dy: -0.35em, text(size: 0.5em, rb))
      // 上側の安全マージン(0.1em) + ルビ高さ(0.5em) + 漢字との隙間(0.15em) = 0.75em を実体として確保
      stack(dir: ttb, v(.3em), base)
    })
  }
}

// =====================================================================
// 推理小説フェアプレイ検証システム（内部ヘルパー・レポート描画）
// =====================================================================
#let _valid-draft-modes = ("release", "writing", "check")

#let _assert-valid-draft-mode(mode, caller) = {
  assert(
    type(mode) == str and mode in _valid-draft-modes,
    message: caller + ": draft-mode は \"release\" / \"writing\" / \"check\" のいずれかを指定してください（指定値: " + repr(mode) + "）",
  )
}

#let _normalize-id-list(val, allow-auto: false) = {
  if allow-auto and val == auto {
    auto
  } else if val == none {
    ()
  } else if type(val) == str {
    (val,)
  } else if type(val) == array {
    val.map(x => str(x))
  } else {
    (str(val),)
  }
}

#let _unique-strs(arr) = {
  let res = ()
  for x in arr {
    if x not in res {
      res.push(x)
    }
  }
  res
}

#let _is-ws(ch) = ch == " " or ch == "\n" or ch == "\r" or ch == "\t"

#let _mystery-colors = (
  mystery: rgb("#b91c1c"),
  clue: rgb("#1d4ed8"),
  red-herring: rgb("#7e22ce"),
  solution: rgb("#15803d"),
  missing: rgb("#991b1b"),
)

#let _mystery-kind-labels = (
  mystery: "謎",
  clue: "伏線",
  red-herring: "ミスリード",
  solution: "解決",
)

// 内部ヘルパー：判型名から (幅mm, 高さmm) を解決
#let _resolve-paper-mm(paper) = {
  if paper == "a6" { (105.0, 148.0) }
  else if paper == "b6" or paper == "iso-b6" { (125.0, 176.0) }
  else if paper == "jis-b6" { (128.0, 182.0) }
  else if paper == "a5" { (148.0, 210.0) }
  else { (105.0, 148.0) }
}

// 内部ヘルパー：footnote を除外してプレーンテキストを抽出（PDFメタデータ用）
#let _plain-text(it) = {
  if it == none { "" }
  else if type(it) == str { it }
  else if type(it) == content {
    let f = it.func()
    if f == footnote { "" }
    else if f == metadata {
      if type(it.value) == dictionary and it.value.at("kind", default: none) == "novel-ruby" {
        _plain-text(it.value.base)
      } else {
        ""
      }
    }
    else if f == [ ].func() { " " }
    else if it.has("text") { it.text }
    else if it.has("children") { if it.children.len() == 0 { "" } else { it.children.map(_plain-text).join("") } }
    else if it.has("child") { _plain-text(it.child) }
    else if it.has("body") { _plain-text(it.body) }
    else { "" }
  } else {
    str(it)
  }
}

// 内部ヘルパー：改訂者パラメータを配列へ正規化（content や footnote を保持）
#let _normalize-revisers(revisers) = {
  if revisers == none {
    ()
  } else if type(revisers) == array {
    revisers.filter(r => _plain-text(r).trim() != "")
  } else {
    if _plain-text(revisers).trim() != "" { (revisers,) } else { () }
  }
}

// 内部ヘルパー：本文から入れ子・ルビ対応の抜粋トークンを再帰抽出
#let _extract-raw-tokens(it) = {
  if it == none {
    ()
  } else if type(it) == str {
    ((kind: "text", text: it),)
  } else if type(it) == content {
    let f = it.func()
    if f == footnote {
      ()
    } else if f == metadata {
      if type(it.value) == dictionary and it.value.at("kind", default: none) == "novel-ruby" {
        ((
          kind: "ruby",
          base: _plain-text(it.value.base),
          rb: _plain-text(it.value.rb),
          inline: it.value.inline,
          open: it.value.open,
          close: it.value.close,
        ),)
      } else {
        ()
      }
    } else if f == [ ].func() or f == linebreak or f == parbreak {
      ((kind: "text", text: " "),)
    } else if f == smartquote {
      ((kind: "text", text: if it.double { "\"" } else { "'" }),)
    } else if it.has("text") {
      ((kind: "text", text: it.text),)
    } else if it.has("children") {
      let out = ()
      for c in it.children {
        for tok in _extract-raw-tokens(c) {
          out.push(tok)
        }
      }
      out
    } else if it.has("child") {
      _extract-raw-tokens(it.child)
    } else if it.has("body") {
      _extract-raw-tokens(it.body)
    } else {
      ()
    }
  } else {
    ((kind: "text", text: str(it)),)
  }
}

#let _build-excerpt(body, max-chars: 40) = {
  let raw-tokens = _extract-raw-tokens(body)
  let norm = ()
  let prev-ws = true
  let pending-ws = false
  for tok in raw-tokens {
    if tok.kind == "ruby" {
      if pending-ws and norm.len() > 0 {
        norm.push((kind: "text", text: " "))
      }
      pending-ws = false
      prev-ws = false
      norm.push(tok)
    } else {
      let buf = ""
      for ch in tok.text.clusters() {
        if _is-ws(ch) {
          if not prev-ws {
            pending-ws = true
            prev-ws = true
          }
        } else {
          if pending-ws and (norm.len() > 0 or buf != "") {
            buf += " "
          }
          pending-ws = false
          prev-ws = false
          buf += ch
        }
      }
      if buf != "" {
        norm.push((kind: "text", text: buf))
      }
    }
  }

  let out = ()
  let count = 0
  let truncated = false
  for tok in norm {
    if truncated {
      break
    }
    if tok.kind == "ruby" {
      let blen = tok.base.clusters().len()
      if count + blen <= max-chars {
        out.push(tok)
        count += blen
      } else if count == 0 {
        out.push(tok)
        count += blen
        truncated = true
      } else {
        truncated = true
      }
    } else {
      let cls = tok.text.clusters()
      let rem = max-chars - count
      if cls.len() <= rem {
        out.push(tok)
        count += cls.len()
      } else {
        if rem > 0 {
          let part = cls.slice(0, rem).join("").trim(at: end)
          if part != "" {
            out.push((kind: "text", text: part))
          }
        }
        truncated = true
      }
    }
  }
  (tokens: out, truncated: truncated)
}

#let _render-excerpt(tokens, truncated) = {
  for tok in tokens {
    if tok.kind == "text" {
      tok.text
    } else if tok.kind == "ruby" {
      _render-ruby-visual(
        tok.base,
        tok.rb,
        inline: tok.inline,
        open: tok.open,
        close: tok.close,
      )
    }
  }
  if truncated { "…" }
}

#let _format-page-label(disp-page, phys-page) = {
  if disp-page == phys-page {
    "p." + str(disp-page)
  } else {
    "p." + str(disp-page) + " (PDF " + str(phys-page) + ")"
  }
}

#let _kind-badge(label, color, fill-bg: auto) = {
  let bg = if fill-bg == auto { color.lighten(90%) } else { fill-bg }
  box(
    fill: bg,
    stroke: 0.5pt + color.lighten(45%),
    radius: 2pt,
    inset: (x: 3.5pt, y: 1.8pt),
    text(size: 7pt, weight: "bold", fill: color, label),
  )
}

// 巻末フェアプレイ検証レポート＆対応表（writing / check 時のみ自動出力）
#let _render-mystery-report(
  draft-mode: "writing",
  title: "",
  serif-stack: ("IPAexMincho", "BIZ UDPMincho", "Noto Serif CJK JP"),
  sans-stack: ("Noto Sans CJK JP",),
) = {
  let mode-label = if draft-mode == "check" { "FINAL CHECK MODE" } else { "WRITING MODE" }
  let mode-color = if draft-mode == "check" { rgb("#7c2d12") } else { rgb("#1e3a8a") }
  let mode-bg = if draft-mode == "check" { rgb("#ffedd5") } else { rgb("#dbeafe") }

  page(
    paper: "a4",
    margin: 15mm,
    header: align(right)[
      #text(font: sans-stack, size: 7.5pt, fill: luma(110))[
        フェアプレイ検証レポート（#mode-label）#if title != "" [ — #title]
      ]
    ],
    footer: context align(center)[
      #text(font: sans-stack, size: 7.5pt, fill: luma(110))[
        Report — PDF p.#here().page()
      ]
    ],
  )[
    #set text(font: serif-stack, size: 8.5pt, fill: rgb("#1f2937"), lang: "ja")
    #set par(first-line-indent: 0pt, justify: false, leading: 0.75em, spacing: 0.55em)
    #show heading: it => block(above: 1.0em, below: 0.5em)[
      #text(font: sans-stack, size: 10pt, weight: "bold", fill: rgb("#111827"))[#it.body]
    ]

    #context {
      let raw = query(<_mystery-item>)

      // モード不一致防御（writing / check 食い違い防止）
      for el in raw {
        assert(
          el.value.tool-mode == draft-mode,
          message: "novel-layout (draft-mode: \"" + draft-mode + "\") と mystery-tools (draft-mode: \"" + el.value.tool-mode + "\") のモードが一致しません。",
        )
      }

      // レポート先頭バナー
      block(
        width: 100%,
        fill: rgb("#f8fafc"),
        stroke: 0.7pt + rgb("#cbd5e1"),
        radius: 3pt,
        inset: (x: 10pt, y: 7pt),
      )[
        #grid(
          columns: (1fr, auto),
          align: horizon,
          [
            #text(font: sans-stack, size: 11.5pt, weight: "bold", fill: rgb("#0f172a"))[
              フェアプレイ検証レポート＆対応表
            ]
            #if title != "" [
              #h(6pt)
              #text(font: sans-stack, size: 8.5pt, fill: luma(100))[#title]
            ]
          ],
          box(
            fill: mode-bg,
            stroke: 0.6pt + mode-color.lighten(30%),
            radius: 2.5pt,
            inset: (x: 6pt, y: 2.5pt),
            text(font: sans-stack, size: 7.8pt, weight: "bold", fill: mode-color, mode-label),
          ),
        )
      ]

      // 0件ガード
      if raw.len() == 0 {
        block(
          width: 100%,
          fill: rgb("#fefce8"),
          stroke: 0.9pt + rgb("#ca8a04"),
          radius: 3pt,
          inset: 9pt,
        )[
          #text(font: sans-stack, size: 9pt, weight: "bold", fill: rgb("#854d0e"))[
            注意：検証要素が0件です
          ]
          #v(3pt)
          検証要素が0件です（`mystery-tools` に `"release"` を渡していないか確認してください）。
        ]
      } else {
        // 全出現インスタンスを配列（index 付き）で保持（ID辞書上書き禁止）
        let items = raw.enumerate().map(((idx, el)) => {
          let loc = el.location()
          let v = el.value
          (
            idx: idx,
            loc: loc,
            disp-page: counter(page).at(loc).first(),
            phys-page: loc.page(),
            kind: v.kind,
            id: v.id,
            target: v.target,
            needs: v.needs,
            uses: v.uses,
            debunks: v.debunks,
            needs-debunk: v.needs-debunk,
            note: v.note,
            excerpt-tokens: v.excerpt-tokens,
            excerpt-truncated: v.excerpt-truncated,
          )
        })

        let mysteries = items.filter(it => it.kind == "mystery")
        let clues = items.filter(it => it.kind == "clue")
        let red-herrings = items.filter(it => it.kind == "red-herring")
        let solutions = items.filter(it => it.kind == "solution")

        let mystery-ids = _unique-strs(mysteries.map(m => m.id))
        let clue-ids = _unique-strs(clues.map(c => c.id))
        let rh-ids = _unique-strs(red-herrings.map(r => r.id))

        // 紐づけ経路の一貫定義（和集合）
        let assoc-mysteries = it => {
          if it.kind == "mystery" {
            (it.id,)
          } else if it.kind == "solution" {
            _unique-strs(it.target)
          } else if it.kind == "clue" {
            let res = ()
            for tid in it.target { res.push(tid) }
            for m in mysteries {
              if m.needs != auto and it.id in m.needs {
                res.push(m.id)
              }
            }
            for s in solutions {
              if s.uses != auto and it.id in s.uses {
                for tid in s.target { res.push(tid) }
              }
            }
            _unique-strs(res)
          } else {
            // red-herring
            let res = ()
            for tid in it.target { res.push(tid) }
            for s in solutions {
              if s.debunks != auto and it.id in s.debunks {
                for tid in s.target { res.push(tid) }
              }
            }
            _unique-strs(res)
          }
        }

        let errors = ()
        let warnings = ()
        let item-errors = range(items.len()).map(_ => ())
        let item-warnings = range(items.len()).map(_ => ())

        // ルール1: 必須伏線の欠損（mystery.needs / solution.uses）
        for m in mysteries {
          if m.needs != auto {
            for cid in m.needs {
              if cid not in clue-ids {
                let extra = if cid in rh-ids { "（ミスリードIDを誤指定）" } else { "" }
                let rmsg = "伏線欠損: " + cid + extra
                errors.push("[ルール1] 謎 " + m.id + " (" + _format-page-label(m.disp-page, m.phys-page) + ") の needs に指定された伏線 " + cid + " が本文中に存在しません" + extra + "。")
                if rmsg not in item-errors.at(m.idx) { item-errors.at(m.idx).push(rmsg) }
              }
            }
          }
        }
        for s in solutions {
          if s.uses != auto {
            for cid in s.uses {
              if cid not in clue-ids {
                let extra = if cid in rh-ids { "（ミスリードIDを誤指定）" } else { "" }
                let rmsg = "伏線欠損: " + cid + extra
                errors.push("[ルール1] 解決 " + s.id + " (" + _format-page-label(s.disp-page, s.phys-page) + ") の uses に指定された伏線 " + cid + " が本文中に存在しません" + extra + "。")
                if rmsg not in item-errors.at(s.idx) { item-errors.at(s.idx).push(rmsg) }
              }
            }
          }
        }

        // ルール2: 否定対象ミスリードの欠損（solution.debunks）
        for s in solutions {
          if s.debunks != auto {
            for rid in s.debunks {
              if rid not in rh-ids {
                let extra = if rid in clue-ids { "（伏線IDを誤指定）" } else { "" }
                let rmsg = "ミスリード欠損: " + rid + extra
                errors.push("[ルール2] 解決 " + s.id + " (" + _format-page-label(s.disp-page, s.phys-page) + ") の debunks に指定されたミスリード " + rid + " が本文中に存在しません" + extra + "。")
                if rmsg not in item-errors.at(s.idx) { item-errors.at(s.idx).push(rmsg) }
              }
            }
          }
        }

        // ルール3: 存在しない謎IDへの参照（target）
        for it in items {
          if it.kind != "mystery" {
            for tid in it.target {
              if tid not in mystery-ids {
                let klabel = _mystery-kind-labels.at(it.kind)
                let rmsg = "謎ID不在: " + tid
                errors.push("[ルール3] " + klabel + " " + it.id + " (" + _format-page-label(it.disp-page, it.phys-page) + ") の target に存在しない謎ID " + tid + " が指定されています。")
                if rmsg not in item-errors.at(it.idx) { item-errors.at(it.idx).push(rmsg) }
              }
            }
          }
        }

        // ルール4: 未解決の謎
        for m in mysteries {
          let m-sols = solutions.filter(s => m.id in s.target)
          if m-sols.len() == 0 {
            let rmsg = "未解決"
            errors.push("[ルール4] 謎 " + m.id + " (" + _format-page-label(m.disp-page, m.phys-page) + ") に対する解決（#solution）が存在しません。")
            if rmsg not in item-errors.at(m.idx) { item-errors.at(m.idx).push(rmsg) }
          }
        }

        // ルール5: 必須伏線の使い忘れ（needs -> uses 漏れ、未解決時は誤爆防止）
        for m in mysteries {
          let m-sols = solutions.filter(s => m.id in s.target)
          if m.needs != auto and m-sols.len() > 0 and m-sols.all(s => s.uses != auto) {
            let all-used = ()
            for s in m-sols {
              for u in s.uses { all-used.push(u) }
            }
            for cid in _unique-strs(m.needs) {
              if cid not in all-used {
                let rmsg = "伏線使い忘れ: " + cid
                errors.push("[ルール5] 謎 " + m.id + " (" + _format-page-label(m.disp-page, m.phys-page) + ") の必須伏線 " + cid + " が、どの解決の uses にも使われていません。")
                if rmsg not in item-errors.at(m.idx) { item-errors.at(m.idx).push(rmsg) }
              }
            }
          }
        }

        // ルール6: 伏線・ミスリードの順序逆転（後出しアンフェア）
        for c in clues {
          let direct-sols = solutions.filter(s => s.uses != auto and c.id in s.uses)
          for s in direct-sols {
            if s.idx < c.idx {
              let rmsg = "後出し: 解決 " + s.id + " より後"
              errors.push("[ルール6] 伏線 " + c.id + " (" + _format-page-label(c.disp-page, c.phys-page) + ") が、自身を uses 指定する解決 " + s.id + " (" + _format-page-label(s.disp-page, s.phys-page) + ") より後に出現しています（後出し）。")
              if rmsg not in item-errors.at(c.idx) { item-errors.at(c.idx).push(rmsg) }
            }
          }
          for mid in assoc-mysteries(c) {
            let m-sols = solutions.filter(s => mid in s.target)
            if m-sols.len() > 0 {
              let m-direct = m-sols.filter(s => s.uses != auto and c.id in s.uses)
              if m-direct.len() == 0 {
                let last-sol = m-sols.last()
                if last-sol.idx < c.idx {
                  let rmsg = "後出し: 謎 " + mid + " 最終解決 " + last-sol.id + " より後"
                  errors.push("[ルール6] 伏線 " + c.id + " (" + _format-page-label(c.disp-page, c.phys-page) + ") が、謎 " + mid + " の最終解決 " + last-sol.id + " (" + _format-page-label(last-sol.disp-page, last-sol.phys-page) + ") より後に出現しています（後出し）。")
                  if rmsg not in item-errors.at(c.idx) { item-errors.at(c.idx).push(rmsg) }
                }
              }
            }
          }
        }

        for r in red-herrings {
          let direct-sols = solutions.filter(s => s.debunks != auto and r.id in s.debunks)
          for s in direct-sols {
            if s.idx < r.idx {
              let rmsg = "後出し: 解決 " + s.id + " より後"
              errors.push("[ルール6] ミスリード " + r.id + " (" + _format-page-label(r.disp-page, r.phys-page) + ") が、自身を debunks 指定する解決 " + s.id + " (" + _format-page-label(s.disp-page, s.phys-page) + ") より後に出現しています（後出し）。")
              if rmsg not in item-errors.at(r.idx) { item-errors.at(r.idx).push(rmsg) }
            }
          }
          for mid in assoc-mysteries(r) {
            let m-sols = solutions.filter(s => mid in s.target)
            if m-sols.len() > 0 {
              let m-direct = m-sols.filter(s => s.debunks != auto and r.id in s.debunks)
              if m-direct.len() == 0 {
                let last-sol = m-sols.last()
                if last-sol.idx < r.idx {
                  let rmsg = "後出し: 謎 " + mid + " 最終解決 " + last-sol.id + " より後"
                  errors.push("[ルール6] ミスリード " + r.id + " (" + _format-page-label(r.disp-page, r.phys-page) + ") が、謎 " + mid + " の最終解決 " + last-sol.id + " (" + _format-page-label(last-sol.disp-page, last-sol.phys-page) + ") より後に出現しています（後出し）。")
                  if rmsg not in item-errors.at(r.idx) { item-errors.at(r.idx).push(rmsg) }
                }
              }
            }
          }
        }

        // ルール7: ID重複（4種類全体）
        let all-ids = _unique-strs(items.map(it => it.id))
        for uid in all-ids {
          let occs = items.filter(it => it.id == uid)
          if occs.len() > 1 {
            let pages-str = occs.map(o => _format-page-label(o.disp-page, o.phys-page)).join(", ")
            errors.push("[ルール7] ID \"" + uid + "\" が " + str(occs.len()) + " 箇所で重複定義されています（" + pages-str + "）。")
            for o in occs {
              let msg = "ID重複（計" + str(occs.len()) + "箇所）"
              if msg not in item-errors.at(o.idx) {
                item-errors.at(o.idx).push(msg)
              }
            }
          }
        }

        // ルール8（check 時エラー） / ルール9（writing 時注意）: 論理引数の auto 残存
        let auto-entries = ()
        for it in items {
          let auto-fields = ()
          if it.kind == "mystery" and it.needs == auto {
            auto-fields.push("needs")
          }
          if it.kind == "solution" {
            if it.uses == auto { auto-fields.push("uses") }
            if it.debunks == auto { auto-fields.push("debunks") }
          }
          if auto-fields.len() > 0 {
            let fstr = auto-fields.join(", ")
            if draft-mode == "check" {
              let rmsg = "auto残存: " + fstr
              errors.push("[ルール8] " + _mystery-kind-labels.at(it.kind) + " " + it.id + " (" + _format-page-label(it.disp-page, it.phys-page) + ") の論理引数 " + fstr + " に auto が残っています。")
              if rmsg not in item-errors.at(it.idx) { item-errors.at(it.idx).push(rmsg) }
            } else {
              auto-entries.push(it.id + "(" + fstr + ")")
              let rmsg = "auto未確定: " + fstr
              if rmsg not in item-warnings.at(it.idx) {
                item-warnings.at(it.idx).push(rmsg)
              }
            }
          }
        }
        if draft-mode == "writing" and auto-entries.len() > 0 {
          warnings.push("[ルール9] 論理引数の auto 未確定が " + str(auto-entries.len()) + " 件あります：" + auto-entries.join(" / "))
        }

        // ルール10: 解決側 uses の needs 登録漏れ（複数謎同時解決の和集合対応）
        for s in solutions {
          if s.uses != auto {
            let valid-targets = s.target.filter(tid => tid in mystery-ids)
            let target-mysteries = mysteries.filter(m => m.id in valid-targets)
            if target-mysteries.len() > 0 and target-mysteries.all(m => m.needs != auto) {
              let all-needs = ()
              for m in target-mysteries {
                for n in m.needs { all-needs.push(n) }
              }
              for cid in _unique-strs(s.uses) {
                if cid not in all-needs {
                  let rmsg = "needs登録漏れ: " + cid
                  warnings.push("[ルール10] 解決 " + s.id + " (" + _format-page-label(s.disp-page, s.phys-page) + ") の uses に含まれる伏線 " + cid + " が、対象謎（" + valid-targets.join(", ") + "）の needs に登録されていません。")
                  if rmsg not in item-warnings.at(s.idx) { item-warnings.at(s.idx).push(rmsg) }
                }
              }
            }
          }
        }

        // ルール11: 謎の提示より先に解決が出現（倒叙等）
        for s in solutions {
          for tid in s.target {
            for m in mysteries.filter(x => x.id == tid) {
              if s.idx < m.idx {
                let rmsg = "謎 " + m.id + " より前に出現"
                warnings.push("[ルール11] 解決 " + s.id + " (" + _format-page-label(s.disp-page, s.phys-page) + ") が、対象の謎 " + m.id + " (" + _format-page-label(m.disp-page, m.phys-page) + ") より前に出現しています。")
                if rmsg not in item-warnings.at(s.idx) { item-warnings.at(s.idx).push(rmsg) }
              }
            }
          }
        }

        // ルール12: 未回収（放置）のミスリード（二重警告防止・複数謎対応）
        let all-debunked = ()
        for s in solutions {
          if s.debunks != auto {
            for d in s.debunks { all-debunked.push(d) }
          }
        }
        for r in red-herrings {
          if r.needs-debunk {
            let valid-mids = assoc-mysteries(r).filter(mid => mid in mystery-ids)
            if valid-mids.len() > 0 {
              let all-m-solved = valid-mids.all(mid => solutions.filter(s => mid in s.target).len() > 0)
              let related-sols = solutions.filter(s => s.target.any(t => t in valid-mids))
              if all-m-solved and related-sols.len() > 0 and related-sols.all(s => s.debunks != auto) {
                if r.id not in all-debunked {
                  let rmsg = "未回収ミスリード"
                  warnings.push("[ルール12] ミスリード " + r.id + " (" + _format-page-label(r.disp-page, r.phys-page) + ") が未回収（どの解決の debunks にも含まれていません）。")
                  if rmsg not in item-warnings.at(r.idx) { item-warnings.at(r.idx).push(rmsg) }
                }
              }
            }
          }
        }

        // ルール13: 孤立・未紐づけ（target: none）
        for c in clues {
          let in-needs = mysteries.any(m => m.needs != auto and c.id in m.needs)
          let in-uses = solutions.any(s => s.uses != auto and c.id in s.uses)
          if c.target.len() == 0 and not in-needs and not in-uses {
            let rmsg = "孤立（未紐づけ）"
            warnings.push("[ルール13] 伏線 " + c.id + " (" + _format-page-label(c.disp-page, c.phys-page) + ") がどの謎・解決にも紐づいていません（孤立）。")
            if rmsg not in item-warnings.at(c.idx) { item-warnings.at(c.idx).push(rmsg) }
          }
        }
        for r in red-herrings {
          let in-debunks = solutions.any(s => s.debunks != auto and r.id in s.debunks)
          if r.target.len() == 0 and not in-debunks {
            let rmsg = "孤立（未紐づけ）"
            warnings.push("[ルール13] ミスリード " + r.id + " (" + _format-page-label(r.disp-page, r.phys-page) + ") がどの謎・解決にも紐づいていません（孤立）。")
            if rmsg not in item-warnings.at(r.idx) { item-warnings.at(r.idx).push(rmsg) }
          }
        }
        for s in solutions {
          if s.target.len() == 0 {
            let rmsg = "孤立（targetなし）"
            warnings.push("[ルール13] 解決 " + s.id + " (" + _format-page-label(s.disp-page, s.phys-page) + ") に target が指定されていません（孤立）。")
            if rmsg not in item-warnings.at(s.idx) { item-warnings.at(s.idx).push(rmsg) }
          }
        }

        // ルール14: 設計メモ（note）未記入件数（構造上の注意と分離した補足情報）
        let missing-note-count = items.filter(it => it.note == auto).len()

        // サマリー枠
        v(4pt)
        if errors.len() == 0 and warnings.len() == 0 {
          block(
            width: 100%,
            fill: rgb("#f0fdf4"),
            stroke: 0.9pt + rgb("#16a34a"),
            radius: 3pt,
            inset: 8pt,
          )[
            #text(font: sans-stack, size: 9.5pt, weight: "bold", fill: rgb("#15803d"))[
              整合性OK（エラー 0 件・構造注意 0 件 / 全 #items.len() 要素）
            ]
            #if missing-note-count > 0 [
              #v(2.5pt)
              #text(font: sans-stack, size: 8pt, fill: rgb("#475569"))[
                ※ 補足（ルール14）：設計メモ（`note`）未記入 #missing-note-count / #items.len() 件（推敲時の内容矛盾チェックのため記入を推奨）
              ]
            ]
          ]
        } else {
          // 数値サマリー行
          block(
            width: 100%,
            fill: rgb("#f8fafc"),
            stroke: 0.5pt + rgb("#e2e8f0"),
            radius: 2.5pt,
            inset: (x: 8pt, y: 5pt),
          )[
            #text(font: sans-stack, size: 8.2pt)[
              全 #items.len() 要素 ／
              #text(weight: "bold", fill: if errors.len() > 0 { rgb("#b91c1c") } else { rgb("#15803d") })[エラー: #errors.len() 件] ／
              #text(weight: "bold", fill: if warnings.len() > 0 { rgb("#a16207") } else { rgb("#15803d") })[構造注意: #warnings.len() 件] ／
              #text(fill: rgb("#475569"))[メモ未記入: #missing-note-count 件]
            ]
          ]

          if errors.len() > 0 {
            block(
              width: 100%,
              fill: rgb("#fef2f2"),
              stroke: 0.9pt + rgb("#dc2626"),
              radius: 3pt,
              inset: 8pt,
            )[
              #text(font: sans-stack, size: 9pt, weight: "bold", fill: rgb("#991b1b"))[
                エラー（要修正）：#errors.len() 件
              ]
              #v(2pt)
              #for msg in errors [
                - #text(size: 8pt, fill: rgb("#7f1d1d"))[#msg]
              ]
            ]
          }

          if warnings.len() > 0 {
            block(
              width: 100%,
              fill: rgb("#fefce8"),
              stroke: 0.9pt + rgb("#ca8a04"),
              radius: 3pt,
              inset: 8pt,
            )[
              #text(font: sans-stack, size: 9pt, weight: "bold", fill: rgb("#854d0e"))[
                確認・注意（構造）：#warnings.len() 件
              ]
              #v(2pt)
              #for msg in warnings [
                - #text(size: 8pt, fill: rgb("#713f12"))[#msg]
              ]
            ]
          }

          if missing-note-count > 0 {
            block(
              width: 100%,
              fill: rgb("#f1f5f9"),
              stroke: 0.6pt + rgb("#94a3b8"),
              radius: 3pt,
              inset: (x: 8pt, y: 5pt),
            )[
              #text(font: sans-stack, size: 8pt, fill: rgb("#334155"))[
                補足（ルール14）：設計メモ（`note`）未記入 #missing-note-count / #items.len() 件
              ]
            ]
          }
        }

        // テーブル1行分（実在要素）を生成するヘルパー
        let make-item-row = it => {
          let klabel = _mystery-kind-labels.at(it.kind)
          let kcolor = _mystery-colors.at(it.kind)
          let errs = item-errors.at(it.idx)
          let warns = item-warnings.at(it.idx)
          let status-cell = if errs.len() == 0 and warns.len() == 0 {
            if it.kind == "red-herring" and not it.needs-debunk {
              text(font: sans-stack, size: 7.4pt, fill: rgb("#475569"))[OK（放置可）]
            } else {
              text(font: sans-stack, size: 7.4pt, weight: "bold", fill: rgb("#15803d"))[OK]
            }
          } else {
            stack(
              dir: ttb,
              spacing: 2pt,
              ..errs.map(e => text(font: sans-stack, size: 7.2pt, weight: "bold", fill: rgb("#b91c1c"))[■ #e]),
              ..warns.map(w => text(font: sans-stack, size: 7.2pt, fill: rgb("#a16207"))[▲ #w]),
            )
          }
          let note-cell = if it.note == auto {
            text(fill: luma(140))[-]
          } else {
            it.note
          }
          (
            _kind-badge(klabel, kcolor),
            text(font: sans-stack, size: 7.8pt, weight: "bold")[#it.id],
            text(font: sans-stack, size: 7.5pt)[#_format-page-label(it.disp-page, it.phys-page)],
            text(size: 7.8pt)[#note-cell],
            par(leading: 0.9em)[#text(size: 7.8pt)[#_render-excerpt(it.excerpt-tokens, it.excerpt-truncated)]],
            status-cell,
          )
        }

        // 欠損行を生成するヘルパー
        let make-missing-row = (mkind, mid) => {
          let mlabel = if mkind == "clue" { "欠損(伏線)" } else { "欠損(ミスリード)" }
          let mstatus = if mkind == "clue" { "■ 伏線欠損（本文中に不在）" } else { "■ ミスリード欠損（本文中に不在）" }
          (
            _kind-badge(mlabel, _mystery-colors.missing, fill-bg: rgb("#fee2e2")),
            text(font: sans-stack, size: 7.8pt, weight: "bold", fill: rgb("#991b1b"))[#mid],
            text(font: sans-stack, size: 7.5pt, fill: luma(140))[-],
            text(size: 7.8pt, fill: luma(140))[-],
            text(size: 7.8pt, fill: rgb("#991b1b"))[本文中に存在しません],
            text(font: sans-stack, size: 7.2pt, weight: "bold", fill: rgb("#b91c1c"))[#mstatus],
          )
        }

        let render-section-table = rows => {
          table(
            columns: (24mm, 21mm, 21mm, 28mm, 1fr, 38mm),
            inset: (x: 4pt, y: 4.5pt),
            align: (center + horizon, left + horizon, left + horizon, left + horizon, left + horizon, left + horizon),
            stroke: 0.4pt + rgb("#cbd5e1"),
            fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else { none },
            table.header(
              text(font: sans-stack, size: 7.5pt, weight: "bold")[種別],
              text(font: sans-stack, size: 7.5pt, weight: "bold")[ID],
              text(font: sans-stack, size: 7.5pt, weight: "bold")[頁],
              text(font: sans-stack, size: 7.5pt, weight: "bold")[設計メモ],
              text(font: sans-stack, size: 7.5pt, weight: "bold")[本文抜粋],
              text(font: sans-stack, size: 7.5pt, weight: "bold")[検証ステータス],
            ),
            ..rows.flatten(),
          )
        }

        // 4-2. 謎IDごとの対応表
        for mid in mystery-ids {
          let m-insts = mysteries.filter(m => m.id == mid)
          let heading-note = if m-insts.first().note != auto { [ — #m-insts.first().note] } else { [] }
          heading(level: 2)[謎 #mid#heading-note]

          // 実在要素（文書出現順・同一インスタンス重複排除）
          let group-items = items.filter(it => mid in assoc-mysteries(it))
          let rows = group-items.map(make-item-row)

          // 欠損行（同一謎表内で重複を1行にまとめ、末尾に追加）
          let missing-clue-ids = ()
          let missing-rh-ids = ()
          for m in m-insts {
            if m.needs != auto {
              for cid in m.needs {
                if cid not in clue-ids and cid not in missing-clue-ids {
                  missing-clue-ids.push(cid)
                }
              }
            }
          }
          for s in solutions.filter(s => mid in s.target) {
            if s.uses != auto {
              for cid in s.uses {
                if cid not in clue-ids and cid not in missing-clue-ids {
                  missing-clue-ids.push(cid)
                }
              }
            }
            if s.debunks != auto {
              for rid in s.debunks {
                if rid not in rh-ids and rid not in missing-rh-ids {
                  missing-rh-ids.push(rid)
                }
              }
            }
          }
          for cid in missing-clue-ids {
            rows.push(make-missing-row("clue", cid))
          }
          for rid in missing-rh-ids {
            rows.push(make-missing-row("red-herring", rid))
          }

          render-section-table(rows)
        }

        // 末尾別表：どの有効な謎にも関連づかない孤立・参照先不明の要素
        let orphan-items = items.filter(it => {
          it.kind != "mystery" and assoc-mysteries(it).filter(mid => mid in mystery-ids).len() == 0
        })
        let orphan-missing-clues = ()
        let orphan-missing-rhs = ()
        for it in orphan-items {
          if it.kind == "solution" {
            if it.uses != auto {
              for cid in it.uses {
                if cid not in clue-ids and cid not in orphan-missing-clues {
                  orphan-missing-clues.push(cid)
                }
              }
            }
            if it.debunks != auto {
              for rid in it.debunks {
                if rid not in rh-ids and rid not in orphan-missing-rhs {
                  orphan-missing-rhs.push(rid)
                }
              }
            }
          }
        }
        if orphan-items.len() > 0 or orphan-missing-clues.len() > 0 or orphan-missing-rhs.len() > 0 {
          heading(level: 2)[孤立・参照先不明の要素]
          let orphan-rows = orphan-items.map(make-item-row)
          for cid in orphan-missing-clues {
            orphan-rows.push(make-missing-row("clue", cid))
          }
          for rid in orphan-missing-rhs {
            orphan-rows.push(make-missing-row("red-herring", rid))
          }
          render-section-table(orphan-rows)
        }
      }
    }
  ]
}

// =====================================================================
// 推理小説フェアプレイ検証ツール（ファクトリ関数）
// =====================================================================
#let mystery-tools(draft-mode) = {
  _assert-valid-draft-mode(draft-mode, "mystery-tools")

  if draft-mode == "release" {
    (
      mystery: (id, needs: auto, note: auto, body) => body,
      clue: (id, target: none, note: auto, body) => body,
      red-herring: (id, target: none, needs-debunk: true, note: auto, body) => body,
      solution: (id, target: none, uses: auto, debunks: auto, note: auto, body) => body,
    )
  } else {
    let wrap = (meta, color, body) => {
      [#metadata(meta)<_mystery-item>] + {
        set text(fill: color)
        body
      }
    }
    (
      mystery: (id, needs: auto, note: auto, body) => {
        let ex = _build-excerpt(body)
        wrap(
          (
            tool-mode: draft-mode,
            kind: "mystery",
            id: str(id),
            target: (),
            needs: _normalize-id-list(needs, allow-auto: true),
            uses: none,
            debunks: none,
            needs-debunk: false,
            note: note,
            excerpt-tokens: ex.tokens,
            excerpt-truncated: ex.truncated,
          ),
          _mystery-colors.mystery,
          body,
        )
      },
      clue: (id, target: none, note: auto, body) => {
        let ex = _build-excerpt(body)
        wrap(
          (
            tool-mode: draft-mode,
            kind: "clue",
            id: str(id),
            target: _normalize-id-list(target, allow-auto: false),
            needs: none,
            uses: none,
            debunks: none,
            needs-debunk: false,
            note: note,
            excerpt-tokens: ex.tokens,
            excerpt-truncated: ex.truncated,
          ),
          _mystery-colors.clue,
          body,
        )
      },
      red-herring: (id, target: none, needs-debunk: true, note: auto, body) => {
        let ex = _build-excerpt(body)
        wrap(
          (
            tool-mode: draft-mode,
            kind: "red-herring",
            id: str(id),
            target: _normalize-id-list(target, allow-auto: false),
            needs: none,
            uses: none,
            debunks: none,
            needs-debunk: needs-debunk,
            note: note,
            excerpt-tokens: ex.tokens,
            excerpt-truncated: ex.truncated,
          ),
          _mystery-colors.red-herring,
          body,
        )
      },
      solution: (id, target: none, uses: auto, debunks: auto, note: auto, body) => {
        let ex = _build-excerpt(body)
        wrap(
          (
            tool-mode: draft-mode,
            kind: "solution",
            id: str(id),
            target: _normalize-id-list(target, allow-auto: false),
            needs: none,
            uses: _normalize-id-list(uses, allow-auto: true),
            debunks: _normalize-id-list(debunks, allow-auto: true),
            needs-debunk: false,
            note: note,
            excerpt-tokens: ex.tokens,
            excerpt-truncated: ex.truncated,
          ),
          _mystery-colors.solution,
          body,
        )
      },
    )
  }
}

// 内部ヘルパー：CeTZ による創元風クラシカル額縁（二重子持ち罫＋四隅・上下オーナメント）
#let _cetz-sogen-frame(pw, ph, accent, bg) = {
  import cetz.draw: *

  // キャンバス領域を厳密に pw × ph に固定
  rect((0, 0), (pw, ph), fill: bg, stroke: none)

  let m1 = 6.8        // 外側太罫の余白 (mm)
  let m2 = m1 + 1.4   // 中間細罫の余白 (mm)
  let m3 = m1 + 2.6   // 内側極細罫の余白 (mm)

  // 三重の古典額縁（子持ち罫）
  rect((m1, m1), (pw - m1, ph - m1), stroke: 1.05pt + accent)
  rect((m2, m2), (pw - m2, ph - m2), stroke: 0.35pt + accent)
  rect((m3, m3), (pw - m3, ph - m3), stroke: 0.25pt + accent.transparentize(48%))

  // 四隅の活版風コーナーオーナメント
  let c-size = 5.4
  for (cx, cy, sx, sy) in (
    (m2, m2, 1.0, 1.0),
    (pw - m2, m2, -1.0, 1.0),
    (m2, ph - m2, 1.0, -1.0),
    (pw - m2, ph - m2, -1.0, -1.0),
  ) {
    // 角領域を地色で軽く抜いてオーナメントを際立たせる
    rect(
      (cx, cy),
      (cx + sx * c-size, cy + sy * c-size),
      fill: bg,
      stroke: none,
    )
    // 角の囲み枠（外縁＋内側の段差 L字）
    line(
      (cx, cy + sy * c-size),
      (cx, cy),
      (cx + sx * c-size, cy),
      stroke: 0.45pt + accent,
    )
    line(
      (cx, cy + sy * c-size),
      (cx + sx * c-size, cy + sy * c-size),
      (cx + sx * c-size, cy),
      stroke: 0.35pt + accent,
    )
    // 内側の小菱形（ロゼット）と中心点
    let mx = cx + sx * (c-size * 0.5)
    let my = cy + sy * (c-size * 0.5)
    let dr = 1.45
    line(
      (mx, my + dr),
      (mx + dr, my),
      (mx, my - dr),
      (mx - dr, my),
      close: true,
      fill: bg,
      stroke: 0.45pt + accent,
    )
    circle((mx, my), radius: 0.45, fill: accent, stroke: none)
  }

  // 上辺・下辺中央のクラシカル菱形オーナメント
  let mid-x = pw / 2.0
  for mid-y in (m2, ph - m2) {
    rect((mid-x - 7.5, mid-y - 1.5), (mid-x + 7.5, mid-y + 1.5), fill: bg, stroke: none)
    line((mid-x - 7.0, mid-y), (mid-x + 7.0, mid-y), stroke: 0.35pt + accent)
    // 中央ダイヤ
    line(
      (mid-x, mid-y + 1.45),
      (mid-x + 2.6, mid-y),
      (mid-x, mid-y - 1.45),
      (mid-x - 2.6, mid-y),
      close: true,
      fill: bg,
      stroke: 0.5pt + accent,
    )
    circle((mid-x, mid-y), radius: 0.45, fill: accent, stroke: none)
    // 左右の飾り点
    circle((mid-x - 4.8, mid-y), radius: 0.4, fill: accent, stroke: none)
    circle((mid-x + 4.8, mid-y), radius: 0.4, fill: accent, stroke: none)
  }
}

// 内部ヘルパー：タイトルと著者間の繊細な菱形飾り罫（CeTZ）
#let _cetz-ornament-rule(width-mm: 36.0, accent: rgb("#1B365D"), bg: rgb("#F7F3E9")) = {
  align(center)[
    #cetz.canvas(length: 1mm, {
      import cetz.draw: *
      let hw = width-mm / 2.0
      line((-hw, 0), (hw, 0), stroke: 0.35pt + accent.transparentize(35%))
      line(
        (0, 1.3),
        (2.4, 0),
        (0, -1.3),
        (-2.4, 0),
        close: true,
        fill: bg,
        stroke: 0.45pt + accent,
      )
      circle((0, 0), radius: 0.4, fill: accent, stroke: none)
      circle((-5.2, 0), radius: 0.35, fill: accent.transparentize(25%), stroke: none)
      circle((5.2, 0), radius: 0.35, fill: accent.transparentize(25%), stroke: none)
    })
  ]
}

// =====================================================================
// 表紙単体関数（創元風クラシカル文庫・#footnote[] ネイティブ対応）
// =====================================================================
#let novel-cover(
  title: "",
  subtitle: none,
  author: "",
  revisers: none,                // 文字列・content または配列
  series: none,                  // レーベル・叢書名（例: "オープン文芸文庫" / none で非表示）
  version: "v1.0.0",             // 版・リビジョン表記（none で非表示）
  date: none,                    // 発行日・改訂日（例: "2026-12-06"）
  license: "Apache License 2.0",
  modified-label: "Modified",    // 改訂者あり時にライセンスへ付記する文字列（none で非表示）
  cover-footnote: none,          // 表紙の脚注コンテンツ（注記テキスト または #footnote[...]）
  cover-footnote-numbering: "*", // 表紙内 #footnote[] の合印形式（"*" | "1" | "※1" など）
  paper: "a6",
  obi-tag: none,                 // 帯左端の縦ラベル（例: "初版" / "改訂版"）
  obi-catch: none,               // 帯のメインキャッチコピー
  obi-text: none,                // 帯の補足文・あらすじ
  bg-color: rgb("#F7F3E9"),      // 象牙色の文庫用紙
  text-color: rgb("#1A1918"),    // 深い墨色
  accent-color: rgb("#1B365D"),  // 枠・飾り罫の色（深藍 / 臙脂 #6B2429 / 深緑 #244736 等）
  obi-color: auto,               // 帯の背景色（auto の場合は accent-color に連動）
  obi-text-color: auto,          // 帯の文字色（auto の場合は bg-color に連動）
  serif-font: ("IPAexMincho", "BIZ UDPMincho", "Noto Serif CJK JP"),
  sans-font: ("IPAexGothic", "BIZ UDPGothic", "Noto Sans CJK JP", "Hiragino Kaku Gothic ProN", "Yu Gothic"),
  reset-page-counter: false,
) = {
  let (pw, ph) = _resolve-paper-mm(paper)

  let reviser-list = _normalize-revisers(revisers)
  let has-revisers = reviser-list.len() > 0

  let has-obi = obi-tag != none or obi-catch != none or obi-text != none
  let obi-h = if has-obi { ph * 0.175 } else { 0.0 }
  let resolved-obi-bg = if obi-color == auto { accent-color } else { obi-color }
  let resolved-obi-fg = if obi-text-color == auto { bg-color } else { obi-text-color }

  // 背景レイヤー：CeTZ による創元風クラシカル額縁
  let bg-layer = align(top + left)[
    #box(width: pw * 1mm, height: ph * 1mm, clip: true)[
      #cetz.canvas(length: 1mm, {
        _cetz-sogen-frame(pw, ph, accent-color, bg-color)
      })
    ]
  ]

  // 前景レイヤー：文庫帯（指定時のみ実物の本のように額縁の上から巻く）
  let fg-layer = if has-obi {
    align(bottom + left)[
      #box(width: pw * 1mm, height: (obi-h + 0.6) * 1mm, clip: true)[
        #place(top + left)[
          #rect(width: pw * 1mm, height: 0.6mm, fill: black.transparentize(84%), stroke: none)
        ]
        #place(bottom + left)[
          #box(
            width: pw * 1mm,
            height: obi-h * 1mm,
            fill: resolved-obi-bg,
            inset: (x: 11mm, y: 4mm),
          )[
            #set text(font: serif-font, fill: resolved-obi-fg, lang: "ja")
            #set par(first-line-indent: 0pt, justify: false)
            #grid(
              columns: if obi-tag != none { (auto, 1fr) } else { (1fr,) },
              column-gutter: 7pt,
              align: horizon,

              ..if obi-tag != none {(
                box(
                  stroke: 0.5pt + resolved-obi-fg.transparentize(30%),
                  inset: (x: 3.5pt, y: 3.5pt),
                  align(center)[
                    #set text(font: sans-font, size: 6.2pt, tracking: 0.06em)
                    #par(leading: 0.32em)[#obi-tag.clusters().join("\n")]
                  ],
                ),
              )} else { () },

              [
                #if obi-catch != none [
                  #par(leading: 0.42em)[
                    #text(size: 9.5pt, tracking: 0.04em, obi-catch)
                  ]
                ]
                #if obi-catch != none and obi-text != none [
                  #v(2.5pt)
                ]
                #if obi-text != none [
                  #par(leading: 0.48em)[
                    #text(
                      font: sans-font,
                      size: 6.4pt,
                      fill: resolved-obi-fg.transparentize(16%),
                      obi-text,
                    )
                  ]
                ]
              ],
            )
          ]
        ]
      ]
    ]
  } else {
    none
  }

  // 額縁の内側全体をページフローにすることで #footnote[] が重なりなくネイティブ動作する
  page(
    paper: paper,
    margin: (
      top: 14mm,
      left: 13.5mm,
      right: 13.5mm,
      bottom: if has-obi { (obi-h + 4.5) * 1mm } else { 13.5mm },
    ),
    header: none,
    footer: none,
    background: bg-layer,
    foreground: fg-layer,
  )[
    #set text(font: serif-font, fill: text-color, lang: "ja")
    #set par(first-line-indent: 0pt, justify: false, leading: 0.52em, spacing: 0pt)

    // 表紙内のネイティブ #footnote[] スタイル設定（本文には波及しない）
    #set footnote(numbering: cover-footnote-numbering)
    #set footnote.entry(
      separator: line(length: 30%, stroke: 0.35pt + accent-color.transparentize(55%)),
      clearance: 4.5pt,
      gap: 2.5pt,
      indent: 0pt,
    )
    #show footnote.entry: set text(
      font: serif-font,
      size: 6.4pt,
      fill: text-color.transparentize(22%),
      tracking: 0.02em,
    )

    // 1. 上部：叢書・レーベル名および控えめな版数・日付
    #align(center)[
      #if series != none [
        #text(
          size: 7.5pt,
          tracking: 0.22em,
          fill: accent-color,
          series,
        )
        #v(3pt)
      ]
      #if version != none or date != none [
        #let meta-parts = ()
        #if version != none { meta-parts.push(str(version)) }
        #if date != none { meta-parts.push(str(date)) }
        #text(
          font: sans-font,
          size: 6pt,
          tracking: 0.14em,
          fill: text-color.transparentize(42%),
          meta-parts.join("  /  "),
        )
      ]
    ]

    #v(0.8fr)

    // 2. 中央：タイトル・サブタイトル・飾り罫・原著者・改訂者
    #align(center)[
      #_cetz-ornament-rule(width-mm: 24.0, accent: accent-color, bg: bg-color)
      #v(7.5mm)

      #par(leading: 0.48em)[
        #text(
          size: 17pt,
          tracking: 0.12em,
          fill: text-color,
          title,
        )
      ]

      #if subtitle != none [
        #v(10pt)
        #par(leading: 0.52em)[
          #text(
            size: 8.5pt,
            tracking: 0.06em,
            fill: text-color.transparentize(25%),
            subtitle,
          )
        ]
      ]

      #v(7.5mm)
      #_cetz-ornament-rule(width-mm: 36.0, accent: accent-color, bg: bg-color)
      #v(8mm)

      // 原著者
      #text(
        size: 10.5pt,
        tracking: 0.16em,
        fill: text-color,
        author,
      )

      // 改訂者（指定時のみ静かに併記）
      #if has-revisers [
        #v(4.5pt)
        #text(
          size: 7.2pt,
          tracking: 0.1em,
          fill: accent-color,
          [改訂 ],
        )
        #text(
          size: 8.2pt,
          tracking: 0.08em,
          fill: text-color.transparentize(15%),
          reviser-list.join([・]),
        )
      ]
    ]

    #v(1.2fr)

    // 3. 下部：奥ゆかしいライセンス表記（出版者標記の位置に配置）
    #if license != none [
      #align(center)[
        #text(
          font: sans-font,
          size: 5.8pt,
          tracking: 0.1em,
          fill: text-color.transparentize(45%),
          [
            #upper(license)
            #if has-revisers and modified-label != none [ — #upper(modified-label)]
          ],
        )
      ]
    ]

    // 4. cover-footnote 引数の処理
    //    - #footnote[...] 自体を渡した場合はそのまま脚注として展開
    //    - 通常テキスト／コンテンツを渡した場合は額縁内下部の注記欄として表示
    #if cover-footnote != none {
        if type(cover-footnote) == content and cover-footnote.func() == footnote {
        cover-footnote
        } else {
          pad(left: 0.5em)[
          #v(5pt)
          #line(length: 30%, stroke: 0.35pt + accent-color.transparentize(55%))
          #v(4.5pt)
          #par(leading: 0.45em)[
            #text(
              size: 6.4pt,
              fill: text-color.transparentize(22%),
              tracking: 0.02em,
              cover-footnote,
            )
          ]
        ]
     }
    }

    // 本文1ページ目のノンブル・脚注番号を確実に 1 から始めるためのリセット
    #if reset-page-counter {
      counter(page).update(0)
    }
    #counter(footnote).update(0)
  ]
}

// =====================================================================
// メインレイアウト関数（表紙 ＋ 本文統合）
// =====================================================================
#let novel-layout(
  title: "",
  subtitle: none,
  author: "",
  revisers: none,
  series: none,
  version: "v1.0.0",
  date: none,
  license: "Apache License 2.0",
  modified-label: "Modified",
  cover-footnote: none,          // 表紙の脚注（テキスト または #footnote[...]）
  cover-footnote-numbering: "*", // 表紙内 #footnote[] の合印形式
  paper: "a6", // "a5", "b6", "jis-b6", "a6" (文庫) など
  margin: (top: 12mm, bottom: 12mm, inside: 9.5mm, outside: 6.5mm),
  font-size: 1.1em,
  leading: 1.0em,
  inline-ruby: false,            // true のとき文書全体のルビをカッコ表記にする
  draft-mode: "release",         // "release" | "writing" | "check"
  last-page-footer: none,        // release 時の最終ページフッターに表示する文字列（none や空文字で通常のページ番号）
  // 表紙オプション
  cover: true,
  obi-tag: none,
  obi-catch: none,
  obi-text: none,
  bg-color: rgb("#F7F3E9"),
  text-color: rgb("#1A1918"),
  accent-color: rgb("#1B365D"),
  obi-color: auto,
  obi-text-color: auto,
  body,
) = {
  _assert-valid-draft-mode(draft-mode, "novel-layout")

  let plain-title = _plain-text(title)
  let plain-author = _plain-text(author)
  let plain-revisers = _normalize-revisers(revisers).map(_plain-text)
  let doc-authors = if plain-revisers.len() == 0 {
    plain-author
  } else {
    (plain-author, ..plain-revisers)
  }

  set document(title: plain-title, author: doc-authors)

  let serif-stack = (
    "IPAexMincho",
    "BIZ UDPMincho",
    "Noto Serif CJK JP",
  )
  let sans-stack = (
    // "IPAexGothic",
    // "BIZ UDPGothic",
    "Noto Sans CJK JP",
    // "Hiragino Kaku Gothic ProN",
    // "Yu Gothic",
  )

  let has-last-page-footer = _plain-text(last-page-footer).trim() != ""
  let footer-font-stack = serif-stack + ("Noto Color Emoji", "DejaVu Sans", "Symbola")

  // 1. 本文用ページ設定（柱では万が一の footnote を非表示にして安全化）
  set page(
    paper: paper,
    margin: margin,
    header: context {
      show footnote: none
      let page-num = counter(page).get().first()
      if page-num > 1 {
        if calc.even(page-num) {
          align(left)[#text(size: 8pt, fill: luma(100))[#title]]
        } else {
                  let phys-page = here().page()
          let chapters = query(heading.where(level: 1)).filter(
            h => h.location().page() <= phys-page
          )
          if chapters.len() > 0 {
            align(right)[#text(size: 8pt, fill: luma(100))[#chapters.last().body]]
          }
        }
      }
    },
    footer: context {
      // 最後のページの「ページ数」を表示する部分は、release 時かつ last-page-footer 指定時のみ任意テキストとする。
      let current = counter(page).get().first()
      align(center)[
        #if draft-mode == "release" and has-last-page-footer and current == counter(page).final().first() {
          text(font: footer-font-stack)[#last-page-footer]
        } else if page.numbering != none {
          counter(page).display()
        } else {
          counter(page).display("1")
        }
      ]
    },
  )

  // 0. ルビ表示モードの状態を文書全体へ反映
  _inline-ruby-state.update(inline-ruby)

  // 2. 表紙ページの描画（有効時）
  if cover {
    novel-cover(
      title: title,
      subtitle: subtitle,
      author: author,
      revisers: revisers,
      series: series,
      version: version,
      date: date,
      license: license,
      modified-label: modified-label,
      cover-footnote: cover-footnote,
      cover-footnote-numbering: cover-footnote-numbering,
      paper: paper,
      obi-tag: obi-tag,
      obi-catch: obi-catch,
      obi-text: obi-text,
      bg-color: bg-color,
      text-color: text-color,
      accent-color: accent-color,
      obi-color: obi-color,
      obi-text-color: obi-text-color,
      serif-font: serif-stack,
      sans-font: sans-stack,
      reset-page-counter: true,
    )
  }

  // 3. 日本語小説のテキスト設定
  set text(
    font: serif-stack,
    size: font-size,
    lang: "ja",
  )

  // 4. 段落設定：行頭一字下げ、両端揃え
  set par(
    first-line-indent: 1em,
    justify: true,
    leading: leading,
    spacing: leading,
  )

 // 5. 見出し設定
  show heading: it => block(spacing: .8em)[
    #text(size: 1.2em, weight: "bold")[#it.body]
  ]

 // 引用ブロックの上下の余白を詰める（デフォルトは 1.2em 程度）
  show quote.where(block: true): body => {
  set block(
    above: 1.0em, // 上の本文との距離
    below: 1.0em, // 下の本文との距離
  )
  show pad: p => p.body // pad(x: 0.5em, p.body) // 左右のインデントを 0.5em に狭める

  body
 }

  if draft-mode == "release" {
    body + context {
      let found = query(<_mystery-item>)
      assert(
        found.len() == 0,
        message: "novel-layout (draft-mode: \"release\"): 本文中に検証用メタデータが " + str(found.len()) + " 件残っています。mystery-tools(\"release\") を使用しているか確認してください。",
      )
    }
  } else {
    body
    _render-mystery-report(
      draft-mode: draft-mode,
      title: plain-title,
      serif-stack: serif-stack,
      sans-stack: sans-stack,
    )
  }
}

// draft-mode について
// ミステリー小説の伏線と謎の対応を確認するための表

/*
  本文側での使い方

  - 単一ファイルでの段階切り替え（"writing" → "check" → "release"）

    #import "templates/novel.typ": *

    // 執筆中: "writing" → 最終チェック: "check" → 入稿・完成: "release"
    #let draft-mode = "writing"
    #let (mystery, clue, red-herring, solution) = mystery-tools(draft-mode)

    #show: novel-layout.with(
      title: [作品タイトル],
      author: "著者名",
      inline-ruby: false,
      draft-mode: draft-mode,
    )

    // 執筆中の最小記述（論理引数は auto 省略可）
    #mystery("M-1", note: "密室で鐘が鳴った謎")[……]

    #red-herring("R-1", target: "M-1", note: "管理人のアリバイ空白")[……]
    #solution("S-1", target: "M-1", note: "風の音による誤認")[……]

    // 最終チェック（"check"）前に needs / uses / debunks を確定
    // #mystery("M-1", needs: "C-1", note: "密室で鐘が鳴った謎")[……]
    // #solution("S-1", target: "M-1", uses: "C-1", debunks: "R-1", note: "風の音による誤認")[……]


// ------------------------------

  draft-mode と4関数を1ファイルに集約し、メインファイルと各章ファイルから共通インポートします。

  draft-config.typ

    #import "templates/novel.typ": mystery-tools

    #let draft-mode = "writing" // "writing" | "check" | "release"（ここ1箇所だけ変更）
    #let (mystery, clue, red-herring, solution) = mystery-tools(draft-mode)

  main.typ

    #import "templates/novel.typ": *
    #import "draft-config.typ": draft-mode

    #show: novel-layout.with(
      title: [長編タイトル],
      author: "著者名",
      draft-mode: draft-mode,
    )

    #include "chapters/ch01.typ"
    #include "chapters/ch02.typ"

  chapters/ch01.typ

    #import "../templates/novel.typ": *
    #import "../draft-config.typ": mystery, clue, red-herring, solution

    = 第一章

    #chika は#clue("C-1", target: "M-1", note: "壊れた窓枠")[窓枠の傷]に気づいた。

   --------
  運用ルール（note: と // コメントの使い分け）

  • note: 引数：巻末対応表の狭い列で本文抜粋と並べて内容矛盾を目視確認するため、10〜20字程度の短い事実メモのみを記入してください（例：note:
  "三時に止まった時計"）。
  • Typst の // コメント：長文の思考メモ・伏線回収の演出意図・推敲TODOなどは note: に書かず、本文近くの // ...
  コメントに逃がすことで、表の視認性を保ちつつ二重管理を防げます。
   --------
*/

// =====================================================================
// 既存ヘルパー関数・シリーズ固有定義（そのまま維持）
// =====================================================================
// ルビ
// 使用例:
//   #ruby("漢字", "かんじ")                 -> 漢字の上にルビ（novel-layout の inline-ruby: true 時はカッコ表記）
//   #ruby("漢字", "かんじ", inline: true)   -> 漢字（かんじ）
//   #ruby("漢字", "かんじ", inline: false)  -> 常に漢字の上にルビ
#let ruby(base, rb, inline: auto, open: "（", close: "）") = {
  [#metadata((
    kind: "novel-ruby",
    base: base,
    rb: rb,
    inline: inline,
    open: open,
    close: close,
  ))<_novel-ruby-meta>#_render-ruby-visual(
    base,
    rb,
    inline: inline,
    open: open,
    close: close,
  )]
}

// 圏点・傍点（強調）
// 使用例: #bouten("ここが重要")
#let bouten(body) = {
  text(top-edge: "bounds")[#body] // 簡易傍点
}

// シーン区切り
#let scene-break() = {
  align(center)[
    #v(1.5em)
    \* \* \*
    #v(1.5em)
  ]
}
