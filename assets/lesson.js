/* lesson.js — shared interactions for the TLA+ teaching workspace.
   Two widgets:
   1. [data-quiz]        multiple-choice quiz with immediate feedback
   2. [data-reveal-group] click-to-reveal panels
   No dependencies. */

(function () {
  "use strict";

  function setupQuizzes() {
    document.querySelectorAll("[data-quiz]").forEach(function (quiz) {
      var questions = Array.from(quiz.querySelectorAll("[data-question]"));
      var scoreEl = quiz.querySelector("[data-quiz-score]");
      var answered = 0;
      var correct = 0;

      questions.forEach(function (question) {
        var options = Array.from(question.querySelectorAll(".quiz-option"));
        var feedback = question.querySelector(".quiz-feedback");
        var explanation = question.querySelector(".quiz-explanation");

        options.forEach(function (option) {
          option.addEventListener("click", function () {
            if (question.dataset.answered === "true") {
              return;
            }
            question.dataset.answered = "true";
            answered += 1;

            var isCorrect = option.getAttribute("data-correct") === "true";
            if (isCorrect) {
              correct += 1;
            }

            options.forEach(function (other) {
              other.disabled = true;
              if (other.getAttribute("data-correct") === "true") {
                other.classList.add("is-correct");
                other.insertAdjacentHTML(
                  "beforeend",
                  ' <span aria-hidden="true">&#10003;</span>'
                );
              }
            });

            if (!isCorrect) {
              option.classList.add("is-wrong");
              option.insertAdjacentHTML(
                "beforeend",
                ' <span aria-hidden="true">&#10007;</span>'
              );
            }

            if (feedback) {
              feedback.innerHTML =
                "<strong>" +
                (isCorrect ? "Correct." : "Not quite.") +
                "</strong> " +
                (explanation ? explanation.innerHTML : "");
              feedback.classList.add("is-visible");
            }

            if (answered === questions.length && scoreEl) {
              scoreEl.innerHTML =
                "You answered <strong>" +
                correct +
                " of " +
                questions.length +
                "</strong> correctly. " +
                (correct === questions.length
                  ? "You can read the spine of a spec."
                  : "Reread section 2 and try again.");
              scoreEl.hidden = false;
            }
          });
        });
      });

      if (scoreEl) {
        scoreEl.hidden = true;
      }
    });
  }

  function setupReveals() {
    document.querySelectorAll("[data-reveal-group]").forEach(function (group) {
      var buttons = Array.from(group.querySelectorAll("[data-reveal-target]"));
      var panels = Array.from(group.querySelectorAll("[data-reveal-panel]"));

      function open(target) {
        buttons.forEach(function (button) {
          var isTarget = button.getAttribute("data-reveal-target") === target;
          button.classList.toggle("is-active", isTarget);
          button.setAttribute("aria-expanded", isTarget ? "true" : "false");
        });
        panels.forEach(function (panel) {
          panel.classList.toggle(
            "is-active",
            panel.getAttribute("data-reveal-panel") === target
          );
        });
      }

      buttons.forEach(function (button) {
        button.addEventListener("click", function () {
          var target = button.getAttribute("data-reveal-target");
          var isOpen = button.getAttribute("aria-expanded") === "true";
          if (isOpen) {
            button.classList.remove("is-active");
            button.setAttribute("aria-expanded", "false");
            panels.forEach(function (panel) {
              panel.classList.remove("is-active");
            });
          } else {
            open(target);
          }
        });
      });

      if (buttons[0]) {
        open(buttons[0].getAttribute("data-reveal-target"));
      }
    });
  }

  function init() {
    setupQuizzes();
    setupReveals();
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})();
