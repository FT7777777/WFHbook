import XCTest
@testable import ScoutCore

final class ResumeEvidenceIntegrationTests: XCTestCase {
    func testResumeProfileDoesNotCreditSkillsOnlyBeingLearned() {
        let profile = resumeProfile("Currently learning Salesforce; used Excel for reports\nNo prior experience with Zendesk")
        XCTAssertTrue(profile.skills.contains { $0.caseInsensitiveCompare("Excel") == .orderedSame })
        XCTAssertFalse(profile.skills.contains { $0.caseInsensitiveCompare("Salesforce") == .orderedSame })
        XCTAssertFalse(profile.skills.contains { $0.caseInsensitiveCompare("Zendesk") == .orderedSame })
    }

    func testOneMissingRequiredToolPreventsAnOtherwiseNearPerfectMatch() {
        var profile = ResumeProfile()
        profile.categories = [Cat.service]
        profile.titleWords = ["customer", "service"]
        profile.skills = ["Excel", "Zendesk", "Microsoft Office", "Word", "Outlook", "HubSpot", "PowerPoint", "Customer service"]
        var job = Job(id: "resume-must-have", title: "Customer Service Representative", company: "Example")
        job.category = Cat.service
        job.degree = "No degree required"
        job.skills = profile.skills + ["Salesforce"]
        job.asks = ["Salesforce is required"]
        let required = matchJob(job, profile)
        XCTAssertLessThanOrEqual(required.percent, 79)
        XCTAssertTrue(required.gaps.contains { $0.contains("Stated required skills") })
        job.asks = ["Salesforce is preferred"]
        XCTAssertGreaterThan(matchJob(job, profile).percent, required.percent)
    }
}

extension ResumeEvidenceIntegrationTests {
    func testRepeatedAlternativesKeepStrongestRequirementOnce() {
        var job = Job(id: "choice", title: "Assistant", company: "Example")
        job.skills = ["Excel", "Salesforce"]
        job.asks = ["Required: Excel or Salesforce"]
        var profile = ResumeProfile()
        profile.skills = ["Excel"]
        let single = matchJob(job, profile)
        XCTAssertTrue(single.good.contains { $0.contains("through Excel") })
        job.asks = ["Preferred: Excel or Salesforce", "Required: Salesforce or Excel", "Excel or Salesforce"]
        let repeated = matchJob(job, profile)
        XCTAssertEqual(repeated.percent, single.percent)
        XCTAssertEqual(repeated.gaps, single.gaps)
        XCTAssertEqual(repeated.good, single.good)
        profile.skills = []
        XCTAssertTrue(matchJob(job, profile).gaps.contains { $0.contains("Stated required skills") })
    }

    func testExpiredPostingLosesListingCreditWithoutChangingResumeFit() throws {
        let now = Date()
        var job = Job(id: "closed", title: "Assistant", company: "Example")
        job.closes = now.addingTimeInterval(60)
        let fit = matchJob(job, ResumeProfile()).percent
        let open = try XCTUnwrap(starParts(job, direct: true, now: now).first { $0.name == "Listing signals" })
        job.closes = now.addingTimeInterval(-60)
        let expired = try XCTUnwrap(starParts(job, direct: true, now: now).first { $0.name == "Listing signals" })
        XCTAssertGreaterThan(open.points, expired.points)
        XCTAssertEqual(expired.points, 0)
        XCTAssertTrue(expired.bad.contains { $0.contains("deadline") })
        XCTAssertEqual(matchJob(job, ResumeProfile()).percent, fit)
    }
}

extension ResumeEvidenceIntegrationTests {
    func testStructuredResumeDatesAndCommaTitleImproveRelevantMatch() throws {
        let now = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-19T12:00:00Z"))
        let title = "Advisor II, Customer Service"
        let category = try XCTUnwrap(categorize(title, includeSenior: true))
        let employer = "Example Financial Services Cooperative Customer Operations Center"
        let profile = resumeProfile("Experience\n\(title) | \(employer) | 07/16/2021–07/14/2024 | Remote", now: now)
        XCTAssertEqual(profile.categories, [category])
        XCTAssertTrue(profile.roleTitleTerms?.contains(["customer", "service"]) == true)
        XCTAssertEqual(profile.years, 2, "A role a few days short of three years must not receive three years of credit")
        XCTAssertEqual(profile.datedRoleYears?[category], 2)
        var job = Job(id: "structured-resume", title: "Customer Service Representative", company: "Example")
        job.category = category
        job.reqs.experience = ["2 years"]
        let match = matchJob(job, profile)
        XCTAssertTrue(match.good.contains { $0.contains("Dated roles in this occupation cover") })
        XCTAssertGreaterThan(match.percent, matchJob(job, ResumeProfile()).percent)
    }

    func testProjectHeadingsDoNotInflateDatedEmployment() throws {
        let now = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-19T12:00:00Z"))
        let title = "Customer Service Representative"
        let category = try XCTUnwrap(categorize(title, includeSenior: true))
        let base = "Experience\n\(title) | Example | 02/2023–03/2024"
        let profile = resumeProfile(base + "\nIndependent Projects | Software\nCustomer Service Advisor | Volunteer Project | 2010–Present", now: now)
        XCTAssertEqual(profile, resumeProfile(base, now: now))
        XCTAssertEqual(profile.datedRoleYears?[category], 1)
    }
}
