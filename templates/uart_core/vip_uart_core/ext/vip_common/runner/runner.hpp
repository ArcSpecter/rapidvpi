// MIT License
//
// Copyright (c) 2024 Rovshan Rustamov
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

// vip_common/runner/runner.hpp
//
// Generic testcase runner/orchestrator.
//
// This lives in vip_common so it can be reused across projects.
// It must not depend on any project-specific Test-derived type.

#ifndef VIP_COMMON_RUNNER_HPP
#define VIP_COMMON_RUNNER_HPP

#include <functional>
#include <initializer_list>
#include <optional>
#include <string>
#include <string_view>
#include <unordered_map>
#include <utility>
#include <vector>

#include "vip_common/common/common.hpp"
#include "vip_common/common/logger.hpp"

namespace vip::common {

class Runner {
public:
    using RunTask = TestBase::RunTask;        // top-level tasks registered into RapidVPI
    using RunUserTask = TestBase::RunUserTask; // awaitable tasks used inside other coroutines

    struct CaseDesc {
        std::string name;
        bool enabled_by_default = true;

        // Optional tags for plan selection.
        std::vector<std::string> tags;

        // Case coroutine body (awaitable).
        std::function<RunUserTask(void)> fn;

        // Empty means the case is applicable to every profile.
        std::vector<std::string> applicable_profiles = {};
    };

    using CaseHook = std::function<void(const CaseDesc&)>;
    using CaseAsyncHook = std::function<RunUserTask(const CaseDesc&)>;
    using CaseVerdictHook = std::function<bool(const CaseDesc&)>;
    using FinalReportHook = std::function<void()>;
    using AfterAllHook = std::function<void()>;

    explicit Runner(TestBase& tb, AfterAllHook after_all = {});

    // Registers the runner's top-level coroutine into RapidVPI.
    // The task name is "case_runner".
    void register_tasks();

    // Adds a testcase to the registry.
    // Names must be unique.
    void add_case(const CaseDesc& c);

    // Sets the active profile. The runner owns the name; empty clears it.
    void set_profile(std::string_view profile) { profile_ = std::string(profile); }

    // Defines an explicit ordered plan, including an intentionally empty plan.
    // Dependencies can reorder cases. A profiled plan must name its prerequisites.
    void set_plan(const std::vector<std::string>& ordered_case_names);

    // Builds an explicit plan from tags, in registration order.
    void set_plan_tagged(std::initializer_list<std::string> tags,
                         bool include_disabled = false);

    // Clears the explicit plan. Runner will then run all enabled_by_default cases.
    void clear_plan();

    // Adds a dependency: case_name must run AFTER after_name.
    // Example: add_after("tc_7", "tc_9") -> tc_9 executes before tc_7.
    void add_after(const std::string& case_name, const std::string& after_name);

    // Optional hooks
    void set_before_case_hook(CaseHook h) { before_case_ = std::move(h); }
    void set_after_case_hook(CaseHook h) { after_case_ = std::move(h); }
    void set_between_case_hook(CaseAsyncHook h) { between_case_ = std::move(h); }

    // True means the case passed its verification checks. Required with a profile.
    // Called after the end checks and before awaited cleanup.
    void set_case_verdict_hook(CaseVerdictHook h) { case_verdict_ = std::move(h); }

    // Nonterminating project report, called once before Runner totals and after_all.
    void set_final_report_hook(FinalReportHook h) { final_report_ = std::move(h); }

    // Additive infrastructure stop used by awaited cleanup when stimulus
    // ownership cannot be proven before the next testcase.
    void request_stop() { stop_requested_ = true; }
    bool stop_requested() const { return stop_requested_; }

    // Called once after the final report and Runner summary, even on errors.
    // Intended for project-owned cleanup such as trace finalization.
    void set_after_all_hook(AfterAllHook h) { after_all_ = std::move(h); }

    // Main runner coroutine (registered as a top-level task).
    RunTask case_runner();

private:
    enum class CaseResult { not_run, not_applicable, passed, failed };

    struct PlannedCase {
        std::string name;
        const CaseDesc* desc = nullptr;
        CaseResult result = CaseResult::not_run;
    };

    struct RunPlan {
        std::vector<PlannedCase> cases;
        bool profile_aware = false;
        bool config_error = false;
    };

    TestBase& tb_;

    std::vector<CaseDesc> cases_;
    std::unordered_map<std::string, std::size_t> name_to_index_;

    std::optional<std::vector<std::string>> plan_;
    std::string profile_;

    // Dependencies: case -> list of prerequisites (must run before case).
    std::unordered_map<std::string, std::vector<std::string>> prereq_;

    CaseHook before_case_;
    CaseHook after_case_;
    CaseAsyncHook between_case_;
    CaseVerdictHook case_verdict_;
    FinalReportHook final_report_;
    AfterAllHook after_all_;
    bool stop_requested_ = false;

    // Logger (VPI backed)
    mutable SimLogger log_;

    RunPlan make_run_plan(const std::string& profile) const;
    void print_results(const RunPlan& plan, const std::string& profile) const;

    static sim_tick_t sim_time_ticks_();
    void log_line_(const std::string& level, const std::string& msg) const;
};

} // namespace vip::common

#endif // VIP_COMMON_RUNNER_HPP
