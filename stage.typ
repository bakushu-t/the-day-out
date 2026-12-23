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

#import "novel.typ": ruby

// 主人公たち
#let chika-full-name = ruby("五月女 千管", "さおとめ ちか")
#let chika = ruby("千管", "ちか")
#let sizuru-full-name = ruby("五十九 四絃", "いそく しずる")
#let sizuru = ruby("四絃", "しずる")
#let reni-full-name = ruby("五六 零日", "ふのぼり れに")
#let reni = ruby("零日", "れに")

// 鳥部
#let toribu = ruby("鳥部", "とりぶ")

// 講義棟四階。シリーズの設定で舞台を間違えないように。
#let fourth_floor() = {
  return "「階段」 「エレベータ」「理科室」「理科準備室」「トイレ」「音響制作・メディア室」「音楽室」「音楽準備室」「音楽（準備・準備室）」。"
}

// カメオ
#let cameo = ruby("湯沢", "ゆさわ")

// 麦秋トリヴィアム高校のエイリアス
#let bakushu-trivium = [#ruby("麦秋", "ばくしゅう")トリヴィアム高校]

// 鼎山のエイリアス
#let kanae-yama = ruby("鼎山", "かなえやま")

// 千金澤のエイリアス
#let chiganezawa = ruby("千金澤", "ちがねざわ")

// 千管と共同研究している林教務員
#let hayashi = [#ruby("林","はやし")教務員]
