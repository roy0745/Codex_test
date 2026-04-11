const winningLines = [
  [0, 1, 2],
  [3, 4, 5],
  [6, 7, 8],
  [0, 3, 6],
  [1, 4, 7],
  [2, 5, 8],
  [0, 4, 8],
  [2, 4, 6]
];

const state = {
  board: Array(9).fill(""),
  currentPlayer: "X",
  locked: false,
  score: {
    X: 0,
    O: 0,
    draw: 0
  }
};

const boardElement = document.getElementById("board");
const cellElements = Array.from(document.querySelectorAll(".cell"));
const turnPill = document.getElementById("turn-pill");
const scoreX = document.getElementById("score-x");
const scoreO = document.getElementById("score-o");
const scoreDraw = document.getElementById("score-draw");
const nextRoundButton = document.getElementById("next-round");
const resetRoundButton = document.getElementById("reset-round");
const resetScoreButton = document.getElementById("reset-score");

function getWinner(board) {
  for (const line of winningLines) {
    const [a, b, c] = line;
    if (board[a] && board[a] === board[b] && board[a] === board[c]) {
      return { player: board[a], line };
    }
  }

  return null;
}

function isDraw(board) {
  return board.every((cell) => cell !== "");
}

function renderBoard() {
  cellElements.forEach((cell, index) => {
    const value = state.board[index];
    cell.textContent = value;
    cell.dataset.player = value;
    cell.disabled = state.locked || value !== "";
    cell.classList.remove("win");
  });
}

function renderScore() {
  scoreX.textContent = String(state.score.X);
  scoreO.textContent = String(state.score.O);
  scoreDraw.textContent = String(state.score.draw);
}

function setStatus(text) {
  turnPill.textContent = text;
}

function highlightLine(line) {
  line.forEach((index) => {
    cellElements[index].classList.add("win");
  });
}

function advanceTurn() {
  state.currentPlayer = state.currentPlayer === "X" ? "O" : "X";
  setStatus(`Player ${state.currentPlayer} to move`);
}

function finishRound(winner) {
  state.locked = true;

  if (winner) {
    state.score[winner.player] += 1;
    setStatus(`Player ${winner.player} wins this round`);
  } else {
    state.score.draw += 1;
    setStatus("Round ends in a draw");
  }

  renderScore();
  renderBoard();

  if (winner) {
    highlightLine(winner.line);
  }
}

function handleMove(index) {
  if (state.locked || state.board[index] !== "") {
    return;
  }

  state.board[index] = state.currentPlayer;
  renderBoard();

  const winner = getWinner(state.board);
  if (winner) {
    finishRound(winner);
    return;
  }

  if (isDraw(state.board)) {
    finishRound(null);
    return;
  }

  advanceTurn();
  renderBoard();
}

function resetRound() {
  state.board = Array(9).fill("");
  state.currentPlayer = "X";
  state.locked = false;
  setStatus("Player X to move");
  renderBoard();
}

function resetScore() {
  state.score = { X: 0, O: 0, draw: 0 };
  renderScore();
  resetRound();
}

boardElement.addEventListener("click", (event) => {
  const target = event.target.closest(".cell");
  if (!target) {
    return;
  }

  handleMove(Number(target.dataset.cellIndex));
});

nextRoundButton.addEventListener("click", resetRound);
resetRoundButton.addEventListener("click", resetRound);
resetScoreButton.addEventListener("click", resetScore);

renderBoard();
renderScore();
setStatus("Player X to move");
