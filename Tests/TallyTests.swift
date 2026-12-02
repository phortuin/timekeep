import Foundation
import Testing
@testable import Timekeep

struct TallyTests {
    let calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    /// On Tuesday 1 December 2026.
    func time(_ hour: Int, _ minute: Int = 0, day: Int = 1) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    var eightToSix: WorkDay { WorkDay(start: time(8), stop: time(18)) }

    @Test func startedAtHalfPastEightTalliesHalfAnHourOfTheFirstHour() {
        let day = WorkDay(start: time(8, 30), stop: time(18))
        let answers = [Answer(from: time(8), to: time(9), work: 1)]
        #expect(tally(answers, from: day.start, to: day.stop) == Split(work: 30 * 60, private: 0))
    }

    @Test func answerSplitsByItsWorkFraction() {
        let answers = [Answer(from: time(9), to: time(10), work: 0.25)]
        #expect(tally(answers, from: time(8), to: time(18)) == Split(work: 15 * 60, private: 45 * 60))
    }

    @Test func answersOfOtherDaysDontCount() {
        let answers = [Answer(from: time(9, day: 1), to: time(10, day: 2), work: 1)]
        #expect(tally(answers, from: time(8, day: 3), to: time(18, day: 3)).total == 0)
    }

    @Test func periodStartsAtTheWorkDayWhenNothingIsAnswered() {
        let yesterday = Answer(from: time(17, day: 1), to: time(18, day: 1), work: 1)
        let day = WorkDay(start: time(8, day: 2), stop: time(18, day: 2))
        #expect(nextPeriod([yesterday], in: day, until: time(10, day: 2))! == (time(8, day: 2), time(10, day: 2)))
    }

    @Test func periodStartsAtTheLastAnswer() {
        let answers = [Answer(from: time(8), to: time(9), work: 1), Answer(from: time(9), to: time(11), work: 0)]
        #expect(nextPeriod(answers, in: eightToSix, until: time(12))! == (time(11), time(12)))
    }

    @Test func laterDaysDontMoveThePeriodStart() {
        let tomorrow = Answer(from: time(8, day: 2), to: time(9, day: 2), work: 1)
        let today = Answer(from: time(8), to: time(9), work: 1)
        #expect(nextPeriod([today, tomorrow], in: eightToSix, until: time(10))! == (time(9), time(10)))
    }

    @Test func startMovedEarlierAsksAboutTheGapFirst() {
        let day = WorkDay(start: time(7, 45), stop: time(18))
        let answers = [Answer(from: time(8), to: time(9), work: 1)]
        #expect(nextPeriod(answers, in: day, until: time(10))! == (time(7, 45), time(8)))
        let filled = answers + [Answer(from: time(7, 45), to: time(8), work: 0)]
        #expect(nextPeriod(filled, in: day, until: time(10))! == (time(9), time(10)))
    }

    @Test func periodOfUnderAMinuteIsntAskedAbout() {
        let answers = [Answer(from: time(8), to: time(9, 59).addingTimeInterval(30), work: 1)]
        #expect(nextPeriod(answers, in: eightToSix, until: time(10)) == nil)
        #expect(nextPeriod(answers, in: eightToSix, until: time(10).addingTimeInterval(30))! == (time(9, 59).addingTimeInterval(30), time(10).addingTimeInterval(30)))
    }

    @Test func shortGapDoesntHideALongerOneAfterIt() {
        let answers = [
            Answer(from: time(8), to: time(9), work: 1),
            Answer(from: time(9).addingTimeInterval(30), to: time(14), work: 1),
        ]
        #expect(nextPeriod(answers, in: eightToSix, until: time(14, 37))! == (time(14), time(14, 37)))
    }

    @Test func nothingToAskWhenAnswered() {
        let answers = [Answer(from: time(8), to: time(10), work: 1)]
        #expect(nextPeriod(answers, in: eightToSix, until: time(10)) == nil)
    }

    @Test func eveningStartStopsBeforeMidnight() {
        // Saturday 5 December, no work day yet.
        let day = startedWorkDay(at: time(19, 10, day: 5), today: nil, calendar: calendar)
        #expect(day == WorkDay(start: time(19, 10, day: 5), stop: time(23, 59, day: 5), started: time(19, 10, day: 5)))
        #expect(startedWorkDay(at: time(23, 59).addingTimeInterval(30), today: nil, calendar: calendar) == nil)
    }

    @Test func earlyStartKeepsTheStop() {
        let today = WorkDay(start: time(9), stop: time(17))
        let day = startedWorkDay(at: time(7, 20).addingTimeInterval(30), today: today, calendar: calendar)
        #expect(day == WorkDay(start: time(7, 20), stop: time(17), started: time(7, 20).addingTimeInterval(30)))
        #expect(startedWorkDay(at: time(10), today: nil, calendar: calendar)?.stop == time(18))
    }

    @Test func startAfterTheStopResumesTheWorkDay() {
        let stopped = WorkDay(start: time(9), stop: time(12), started: time(9, 5))
        #expect(startedWorkDay(at: time(14, 10), today: stopped, calendar: calendar) == WorkDay(start: time(9), stop: time(18), started: time(9, 5)))
        #expect(startedWorkDay(at: time(19), today: stopped, calendar: calendar)?.stop == time(23, 59))
    }

    @Test func nothingToStartDuringTheWorkDay() {
        #expect(startedWorkDay(at: time(10), today: WorkDay(start: time(9), stop: time(18)), calendar: calendar) == nil)
    }

    @Test func stopWorkNowNeedsAMinuteOfWork() {
        let day = WorkDay(start: time(10, 7), stop: time(18))
        #expect(stoppedWorkDay(day, at: time(10, 7).addingTimeInterval(50), calendar: calendar) == nil)
        #expect(stoppedWorkDay(day, at: time(12, 30).addingTimeInterval(20), calendar: calendar) == WorkDay(start: time(10, 7), stop: time(12, 30)))
        let started = WorkDay(start: time(9), stop: time(18), started: time(10, 7))
        #expect(stoppedWorkDay(started, at: time(12), calendar: calendar)?.started == time(10, 7))
        #expect(stoppedWorkDay(day, at: time(19), calendar: calendar) == nil)
    }

    @Test func uncoveredSkipsWhatsAnswered() {
        let answers = [Answer(from: time(9), to: time(10), work: 1), Answer(from: time(11), to: time(11, 30), work: 0)]
        let parts = uncovered(answers, from: time(8), to: time(12))
        #expect(parts.map(\.from) == [time(8), time(10), time(11, 30)])
        #expect(parts.map(\.to) == [time(9), time(11), time(12)])
        #expect(uncovered(answers, from: time(9), to: time(10)).isEmpty)
    }

    @Test func shownPartsAddUpToTheShownTotal() {
        let shown = Split(work: 48.5 * 60, private: 48.5 * 60).shown
        #expect(shown == Split(work: 49 * 60, private: 48 * 60))
        #expect(formatHours(shown.total) == "1:37")
    }

    @Test func checkInsComeOnTheHourUntilTheStop() {
        let times = checkInTimes(in: eightToSix, calendar: calendar)
        #expect(times == (9...18).map { time($0) })
    }

    @Test func stopMidHourIsACheckInToo() {
        let day = WorkDay(start: time(8, 30), stop: time(10, 45))
        #expect(checkInTimes(in: day, calendar: calendar) == [time(9), time(10), time(10, 45)])
    }

    @Test func workShareIsWorkOfWhatsLogged() {
        #expect(Split(work: 2.5 * 60 * 60, private: 1.5 * 60 * 60).workShare == 0.625)
        #expect(Split().workShare == nil)
    }

    @Test func startChoicesRunFromEightToAnHourAfterTheStart() {
        let times = startChoices(startedAt: time(11), calendar: calendar)
        #expect(times.first == time(8))
        #expect(times.last == time(12))
        #expect(times.count == 17)
        #expect(startChoices(startedAt: time(11, 10), calendar: calendar).last == time(13))
    }

    @Test func startChoicesBeginEarlierForAnEarlyStart() {
        let times = startChoices(startedAt: time(7, 30), calendar: calendar)
        #expect(times.first == time(7))
        #expect(times.last == time(9))
    }

    @Test func startChoicesStayOnTheSameDay() {
        #expect(startChoices(startedAt: time(23, 30), calendar: calendar).last == time(23, 45))
    }

    @Test func submenuOffersQuarterHoursTwoHoursEitherSide() {
        let times = quarterHours(around: time(8, 40), calendar: calendar)
        #expect(times.first == time(6, 30))
        #expect(times.last == time(10, 30))
        #expect(times.count == 17)
        #expect(times.contains(time(8, 30)))
    }

    @Test func submenuStaysOnTheSameDay() {
        let times = quarterHours(around: time(23, 0), calendar: calendar)
        #expect(times.last == time(23, 45))
    }

    @Test func unansweredIsTheWorkDaySoFarWithoutAnswers() {
        let answers = [Answer(from: time(8), to: time(10), work: 1)]
        #expect(unanswered(answers, in: eightToSix, at: time(11, 30)) == 90 * 60)
        #expect(unanswered(answers, in: eightToSix, at: time(20)) == 8 * 60 * 60)
        #expect(unanswered([], in: eightToSix, at: time(7)) == 0)
    }

    @Test func hoursAndDurations() {
        #expect(formatHours(130 * 60) == "2:10")
        #expect(formatHours(5 * 60) == "0:05")
        #expect(formatDuration(40 * 60) == "40 min")
        #expect(formatDuration(2 * 60 * 60) == "2 h")
        #expect(formatDuration(91 * 60) == "1 h 31 min")
    }

    @Test func untrackedTimeInHoursAndMinutes() {
        #expect(untracked(97 * 60) == "1:37 of untracked time")
        #expect(untracked(40 * 60) == "0:40 of untracked time")
    }
}
