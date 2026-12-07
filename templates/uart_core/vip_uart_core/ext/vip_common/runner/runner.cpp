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

// vip_common/runner/runner.cpp
#include "vip_common/runner/runner.hpp"

#include <algorithm>
#include <exception>
#include <iomanip>
#include <set>
#include <sstream>

namespace vip::common {

sim_tick_t Runner::sim_time_ticks_() {
    return sim_time_ticks();
}

void Runner::log_line_(const std::string& level, const std::string& msg) const {
    log_ << "# [runner][" << level << "][" << sim_time_ticks_()
         << "] " << msg << std::endl;
}

Runner::Runner(TestBase& tb, AfterAllHook after_all)
    : tb_(tb)
    , after_all_(std::move(after_all))
    , log_() {}

void Runner::register_tasks() {
    tb_.registerTest("case_runner", [this]() { return this->case_runner().handle; });
}

void Runner::add_case(const CaseDesc& c) {
    // Enforce unique names.
    if (name_to_index_.find(c.name) != name_to_index_.end()) {
        log_line_("FAIL", "duplicate case name registered: " + c.name);
        return;
    }

    name_to_index_[c.name] = cases_.size();
    cases_.push_back(c);
}

void Runner::set_plan(const std::vector<std::string>& ordered_case_names) {
    plan_ = ordered_case_names;
}

void Runner::clear_plan() {
    plan_.reset();
}

void Runner::set_plan_tagged(std::initializer_list<std::string> tags,
                             const bool include_disabled) {
    std::vector<std::string> plan;
    plan.reserve(cases_.size());

    for (const auto& c : cases_) {
        if (!include_disabled && !c.enabled_by_default) {
            continue;
        }

        bool hit = false;
        for (const auto& t : c.tags) {
            for (const auto& want : tags) {
                if (t == want) {
                    hit = true;
                    break;
                }
            }
            if (hit) break;
        }

        if (hit) plan.push_back(c.name);
    }

    set_plan(plan);
}

void Runner::add_after(const std::string& case_name, const std::string& after_name) {
    prereq_[case_name].push_back(after_name);
}

Runner::RunTask Runner::case_runner() {
    stop_requested_ = false;
    const std::string profile = profile_;
    const sim_tick_t runner_start_tick = sim_time_ticks_();
    log_line_("INFO",
              "vpi_precision_exp10=" + std::to_string(tb_.vpiTimePrecisionExp10())
              + " tick_unit=" + tick_unit_label(tb_));

    auto run = make_run_plan(profile);
    const auto stop_for_exception = [this](const std::string& stage, std::exception_ptr error) {
        request_stop();
        try {
            std::rethrow_exception(error);
        } catch (const std::exception& e) {
            log_line_("FAIL", stage + " threw: " + e.what());
        } catch (...) {
            log_line_("FAIL", stage + " threw an unknown exception");
        }
    };

    if (!run.config_error) {
        const auto runnable = std::count_if(run.cases.begin(), run.cases.end(),
            [](const PlannedCase& c) { return c.result == CaseResult::not_run; });
        if (runnable == 0) {
            log_line_("INFO", "no applicable cases selected to run.");
        } else {
            log_line_("INFO", "running " + std::to_string(runnable) + " case(s)");
        }

        std::size_t case_number = 0;
        for (auto& planned : run.cases) {
            if (planned.result == CaseResult::not_applicable) {
                continue;
            }
            const CaseDesc& c = *planned.desc;
            const char* stage = "before-case hook";
            try {
                if (before_case_) {
                    before_case_(c);
                }
                if (!stop_requested_) {
                    const std::string case_label = "case " + std::to_string(++case_number) + "/"
                                                   + std::to_string(runnable);
                    const sim_tick_t case_start_tick = sim_time_ticks_();
                    log_line_("INFO", case_label + " start: " + c.name);

                    planned.result = CaseResult::failed;
                    try {
                        co_await c.fn();
                    } catch (...) {
                        stop_for_exception("case body for " + c.name, std::current_exception());
                    }

                    const sim_tick_t case_delta_tick = delta_ticks(case_start_tick, sim_time_ticks_());
                    log_line_("INFO", case_label + " end: " + c.name
                                      + " delta_ticks=" + std::to_string(case_delta_tick)
                                      + " delta_ns=" + format_ns(ticks_to_ns(tb_, case_delta_tick)));

                    stage = "after-case hook";
                    if (after_case_) {
                        after_case_(c);
                    }
                    stage = "case verdict hook";
                    if (!stop_requested_ && (!case_verdict_ || case_verdict_(c))) {
                        planned.result = CaseResult::passed;
                    }
                }
            } catch (...) {
                stop_for_exception(std::string(stage) + " for " + c.name, std::current_exception());
            }

            try {
                if (between_case_) {
                    co_await between_case_(c);
                }
            } catch (...) {
                stop_for_exception("between-case hook for " + c.name, std::current_exception());
            }

            if (stop_requested_) {
                if (planned.result == CaseResult::passed) {
                    planned.result = CaseResult::failed;
                }
                log_line_("FAIL", "stopping before next testcase after infrastructure failure: " +
                                      c.name);
                break;
            }
        }
    }

    const sim_tick_t runner_delta_tick = delta_ticks(runner_start_tick, sim_time_ticks_());
    log_line_("INFO",
              "runner done. total_delta_ticks=" + std::to_string(runner_delta_tick)
              + " total_delta_ns=" + format_ns(ticks_to_ns(tb_, runner_delta_tick)));

    if (final_report_) {
        try {
            final_report_();
        } catch (...) {
            stop_for_exception("final report hook", std::current_exception());
        }
    }
    if (run.profile_aware || case_verdict_) {
        print_results(run, profile);
    }

    if (after_all_) {
        after_all_();
    }
    co_return;
}

Runner::RunPlan Runner::make_run_plan(const std::string& profile) const {
    RunPlan run;
    run.profile_aware = !profile.empty();

    const auto config_fail = [&](const std::string& message) {
        run.config_error = true;
        log_line_("FAIL", "configuration: " + message);
    };
    const auto lookup = [&](const std::string& name) -> const CaseDesc* {
        const auto it = name_to_index_.find(name);
        return it == name_to_index_.end() ? nullptr : &cases_[it->second];
    };
    const auto applicable = [&](const CaseDesc& c) {
        const auto& profiles = c.applicable_profiles;
        return profile.empty() || profiles.empty()
            || std::find(profiles.begin(), profiles.end(), profile) != profiles.end();
    };

    std::unordered_map<std::string, std::size_t> rank;
    const auto select = [&](const std::string& name, const CaseDesc* desc) {
        if (!rank.emplace(name, run.cases.size()).second) {
            config_fail("duplicate selected case: " + name);
            return;
        }

        PlannedCase planned{name, desc};
        if (!desc) {
            config_fail("selected case not registered: " + name);
        } else if (!applicable(*desc)) {
            planned.result = CaseResult::not_applicable;
        } else {
            if (!desc->applicable_profiles.empty()) {
                run.profile_aware = true;
                if (profile.empty()) {
                    config_fail("selected case " + name + " requires an active profile");
                }
            }
            if (!desc->fn) {
                config_fail("case has no function: " + name);
            }
        }

        run.cases.push_back(std::move(planned));
    };

    if (plan_) {
        for (const auto& name : *plan_) {
            select(name, lookup(name));
        }
    } else {
        for (const auto& c : cases_) {
            if (c.enabled_by_default) {
                select(c.name, &c);
            }
        }
    }

    for (const auto& entry : prereq_) {
        if (!lookup(entry.first)) {
            config_fail("dependency refers to unregistered dependent: " + entry.first);
        }
    }

    // Unprofiled legacy plans and default selection may pull in prerequisites.
    const bool expand_prerequisites = !plan_ || !run.profile_aware;
    const std::size_t initial_count = run.cases.size();
    for (std::size_t i = 0; i < run.cases.size(); ++i) {
        const auto* desc = run.cases[i].desc;
        if (!desc || run.cases[i].result == CaseResult::not_applicable) {
            continue;
        }
        const auto deps = prereq_.find(desc->name);
        if (deps == prereq_.end()) {
            continue;
        }
        for (const auto& name : deps->second) {
            const auto* prerequisite = lookup(name);
            const std::string requirement = "case " + desc->name + " requires prerequisite " + name;
            if (!prerequisite) {
                config_fail(requirement + ", which is not registered");
            } else if (!applicable(*prerequisite)) {
                config_fail(requirement + ", which is not applicable to profile " + profile);
            } else if (rank.find(name) == rank.end()) {
                if (expand_prerequisites) {
                    select(name, prerequisite);
                } else {
                    config_fail(requirement + ", which is omitted from the explicit plan");
                }
            }
        }
    }

    if (run.profile_aware && !case_verdict_) {
        config_fail("profile-aware execution requires a case verdict hook");
    }

    // Preserve the original rank of selected cases. Expanded prerequisites
    // follow in registration order for the stable topological sort.
    if (run.cases.size() > initial_count) {
        std::sort(run.cases.begin() + initial_count, run.cases.end(),
                  [](const PlannedCase& a, const PlannedCase& b) { return a.desc < b.desc; });
        for (std::size_t i = initial_count; i < run.cases.size(); ++i) {
            rank.at(run.cases[i].name) = i;
        }
    }

    std::vector<std::size_t> indegree(run.cases.size());
    std::vector<std::vector<std::size_t>> successors(run.cases.size());
    for (std::size_t i = 0; i < run.cases.size(); ++i) {
        if (!run.cases[i].desc || run.cases[i].result == CaseResult::not_applicable) {
            continue;
        }
        const auto deps = prereq_.find(run.cases[i].name);
        if (deps == prereq_.end()) {
            continue;
        }
        for (const auto& name : deps->second) {
            const auto r = rank.find(name);
            if (r != rank.end() && run.cases[r->second].desc
                && run.cases[r->second].result != CaseResult::not_applicable) {
                successors[r->second].push_back(i);
                ++indegree[i];
            }
        }
    }

    // Taking the earliest ready rank keeps plan order wherever the edges allow.
    std::set<std::size_t> ready;
    for (std::size_t i = 0; i < indegree.size(); ++i) {
        if (indegree[i] == 0) {
            ready.insert(i);
        }
    }
    std::vector<std::size_t> order;
    order.reserve(run.cases.size());
    while (!ready.empty()) {
        const auto i = *ready.begin();
        ready.erase(ready.begin());
        order.push_back(i);
        for (const auto next : successors[i]) {
            if (--indegree[next] == 0) {
                ready.insert(next);
            }
        }
    }

    if (order.size() != run.cases.size()) {
        config_fail("dependency cycle in selected applicable cases");
        return run;
    }

    std::vector<PlannedCase> ordered;
    ordered.reserve(order.size());
    for (const auto i : order) {
        ordered.push_back(std::move(run.cases[i]));
    }
    run.cases = std::move(ordered);
    return run;
}

void Runner::print_results(const RunPlan& run, const std::string& profile) const {
    int name_width = 4;
    for (const auto& c : run.cases) {
        name_width = std::max(name_width, static_cast<int>(c.name.size()));
    }

    const std::string profile_label = profile.empty() ? "<unset>" : profile;
    std::ostringstream table;
    table << "[RUNNER] Active profile: " << profile_label << '\n'
          << "[RUNNER] " << std::left << std::setw(name_width) << "Case" << "  Result\n";

    std::size_t passed = 0;
    std::size_t failed = 0;
    std::size_t not_applicable = 0;
    std::size_t not_run = 0;
    for (const auto& c : run.cases) {
        table << "[RUNNER] " << std::setw(name_width) << c.name << "  ";
        switch (c.result) {
        case CaseResult::passed:
            ++passed;
            table << "PASS\n";
            break;
        case CaseResult::failed:
            ++failed;
            table << "FAIL\n";
            break;
        case CaseResult::not_applicable:
            ++not_applicable;
            table << "N/A\n";
            break;
        case CaseResult::not_run:
            ++not_run;
            table << "NOT_RUN\n";
            break;
        }
    }

    const auto executed = passed + failed;
    const bool success = !run.config_error && !stop_requested_ && executed != 0
                         && failed == 0 && not_run == 0;
    const char* result = success ? "PASS" : "FAIL";
    table << "[RUNNER] Selected: " << run.cases.size() << "  Executed: " << executed
          << "  Passed: " << passed << "  Failed: " << failed
          << "  Not applicable: " << not_applicable;
    if (not_run != 0) {
        table << "  Not run: " << not_run;
    }
    table << "  Overall: " << result;
    log_ << table.str() << std::endl;

    std::ostringstream total;
    total << "[RUNNER][TOTAL] profile=" << profile_label
          << " selected=" << run.cases.size() << " executed=" << executed
          << " passed=" << passed << " failed=" << failed
          << " not_applicable=" << not_applicable << " not_run=" << not_run
          << " result=" << result;
    log_ << total.str() << std::endl;
}

} // namespace vip::common
