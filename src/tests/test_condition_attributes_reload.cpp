// Copyright 2023 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.
#include "../otpch.h"
#include "../condition.h"
#include "../player.h"
#include "test_support.h"

#include <cstring>

struct ConditionReloadTestAccess
{
	static void seed(Player& player) { player.magLevel = 5; }
};

namespace {
constexpr int32_t remaining = 3'596'000;
constexpr uint32_t sub = 7123;
constexpr ConditionParam_t skillParams[] = {
    CONDITION_PARAM_SKILL_FIST, CONDITION_PARAM_SKILL_CLUB, CONDITION_PARAM_SKILL_SWORD,
    CONDITION_PARAM_SKILL_AXE, CONDITION_PARAM_SKILL_DISTANCE, CONDITION_PARAM_SKILL_SHIELD,
    CONDITION_PARAM_SKILL_FISHING};
constexpr ConditionParam_t specialParams[] = {
    CONDITION_PARAM_SPECIALSKILL_CRITICALHITCHANCE, CONDITION_PARAM_SPECIALSKILL_CRITICALHITAMOUNT,
    CONDITION_PARAM_SPECIALSKILL_LIFELEECHCHANCE, CONDITION_PARAM_SPECIALSKILL_LIFELEECHAMOUNT,
    CONDITION_PARAM_SPECIALSKILL_MANALEECHCHANCE, CONDITION_PARAM_SPECIALSKILL_MANALEECHAMOUNT};
constexpr ConditionParam_t rates[] = {
    CONDITION_PARAM_EXPERIENCERATE_BASE, CONDITION_PARAM_EXPERIENCERATE_LOW_LEVEL,
    CONDITION_PARAM_EXPERIENCERATE_BONUS, CONDITION_PARAM_EXPERIENCERATE_STAMINA};

std::string encode(Condition& c)
{
	PropWriteStream out;
	c.serialize(out);
	out.write<uint8_t>(CONDITIONATTR_END);
	return std::string(out.getStream());
}

Condition_ptr decode(std::string_view bytes)
{
	PropStream in;
	in.init(bytes.data(), bytes.size());
	auto c = Condition::createCondition(in);
	if (!c || !c->unserialize(in) || in.size() != 0) {
		return nullptr;
	}
	return c;
}

// Independent of the attribute writer. Use the original header and enumerate
// exactly the fields emitted by the P1 writer, including the four trailing tags.
std::string fixture(bool legacy)
{
	PropWriteStream out;
	ConditionAttributes header(CONDITIONID_DEFAULT, CONDITION_ATTRIBUTES, remaining, true, sub);
	header.Condition::serialize(out);
	const auto add = [&](uint8_t tag, int32_t value) {
		out.write<uint8_t>(tag);
		out.write<int32_t>(value);
	};
	for (int i = 0; i < 7; ++i) {
		add(CONDITIONATTR_SKILLS, i + 1);
	}
	for (int value : {0, 0, 0, 5, -2}) {
		add(CONDITIONATTR_STATS, value);
	}
	out.write<uint8_t>(CONDITIONATTR_DISABLEDEFENSE);
	out.write<uint8_t>(1);
	for (int i = 0; i < 6; ++i) {
		add(CONDITIONATTR_SPECIALSKILLS, 21 + i);
	}
	for (int i = 0; i < 4; ++i) {
		add(legacy ? CONDITIONATTR_SPECIALSKILLS : CONDITIONATTR_EXPERIENCERATE, 101 + i);
	}
	out.write<uint8_t>(CONDITIONATTR_END);
	return std::string(out.getStream());
}
} // namespace

TEST_CASE(canonical_and_legacy_round_trip_with_fresh_player)
{
	auto original = Condition::createCondition(CONDITIONID_DEFAULT, CONDITION_ATTRIBUTES, remaining, 0, true, sub);
	CHECK(original);
	CHECK(original->setParam(CONDITION_PARAM_STAT_MAGICPOINTS, 5));
	CHECK(original->setParam(CONDITION_PARAM_STAT_CAPACITY, -2));
	CHECK(original->setParam(CONDITION_PARAM_DISABLE_DEFENSE, 1));
	for (int i = 0; i < 7; ++i) {
		CHECK(original->setParam(skillParams[i], 1 + i));
	}
	for (int i = 0; i < 6; ++i) {
		CHECK(original->setParam(specialParams[i], 21 + i));
	}
	for (int i = 0; i < 4; ++i) {
		CHECK(original->setParam(rates[i], 101 + i));
	}
	CHECK(encode(*original) == fixture(false));
	original.reset();

	for (bool legacy : {false, true}) {
		auto c = decode(fixture(legacy));
		CHECK(c && c->getTicks() == remaining && c->getSubId() == sub);
		CHECK(c->getParam(CONDITION_PARAM_STAT_MAGICPOINTS) == 5);
		CHECK(c->getParam(CONDITION_PARAM_STAT_CAPACITY) == -2);
		CHECK(c->getParam(CONDITION_PARAM_DISABLE_DEFENSE) == 1);
		CHECK(encode(*c) == fixture(false));
		Player cold(nullptr);
		ConditionReloadTestAccess::seed(cold);
		CHECK(cold.getMagicLevel() == 5);
		CHECK(c->startCondition(&cold));
		CHECK(cold.getBaseMagicLevel() == 5 && cold.getMagicLevel() == 10);
		CHECK(c->getTicks() == remaining);
		for (int i = 0; i < 7; ++i) {
			CHECK(c->getParam(skillParams[i]) == 1 + i);
		}
		for (int i = 0; i < 6; ++i) {
			CHECK(cold.getSpecialSkill(i) == 21 + i);
		}
		for (int i = 0; i < 4; ++i) {
			CHECK(c->getParam(rates[i]) == 101 + i);
			CHECK(cold.getExperienceRate(static_cast<ExperienceRateType>(i + 1)) == 101 + i);
		}
		c->endCondition(&cold);
		CHECK(cold.getMagicLevel() == 5);
		CHECK(cold.getSpecialSkill(5) == 0);
	}
}

TEST_CASE(magic_only_with_zero_experience_rates_survives_two_reloads)
{
	std::string bytes;
	{
		Player first(nullptr);
		ConditionReloadTestAccess::seed(first);
		ConditionAttributes effect(CONDITIONID_COMBAT, CONDITION_ATTRIBUTES, remaining);
		CHECK(effect.setParam(CONDITION_PARAM_STAT_MAGICPOINTS, 5));
		CHECK(effect.startCondition(&first));
		CHECK(first.getMagicLevel() == 10);
		bytes = encode(effect);
		effect.endCondition(&first);
	}
	// Reproduce the old writer with all rate values zero. The next writer must normalize it.
	const auto canonical = bytes;
	for (size_t i = bytes.size() - 21; i < bytes.size() - 1; i += 5) {
		CHECK(bytes[i] == CONDITIONATTR_EXPERIENCERATE);
		bytes[i] = CONDITIONATTR_SPECIALSKILLS;
	}
	for (int pass = 0; pass < 2; ++pass) {
		Player fresh(nullptr);
		ConditionReloadTestAccess::seed(fresh);
		auto effect = decode(bytes);
		CHECK(effect && effect->getTicks() == remaining);
		CHECK(effect->startCondition(&fresh));
		CHECK(fresh.getBaseMagicLevel() == 5 && fresh.getMagicLevel() == 10);
		bytes = encode(*effect);
		CHECK(bytes == canonical);
		effect->endCondition(&fresh);
		CHECK(fresh.getMagicLevel() == 5);
	}
}

TEST_CASE(incomplete_mixed_and_extra_attributes_are_not_published)
{
	for (bool legacy : {false, true}) {
		const auto good = fixture(legacy);
		for (size_t n = 0; n < good.size(); ++n) {
			CHECK(!decode(std::string_view(good).substr(0, n)));
		}
		const auto suffix = good.size() - 1 - 4 * 5;
		for (int mask = 1; mask < 15; ++mask) {
			auto mixed = good;
			for (int i = 0; i < 4; ++i) {
				mixed[suffix + 5 * i] = (mask & (1 << i)) ? CONDITIONATTR_SPECIALSKILLS : CONDITIONATTR_EXPERIENCERATE;
			}
			CHECK(!decode(mixed));
		}
		const auto defense = suffix - 6 * 5 - 2;
		for (size_t p : {defense - 12 * 5, defense - 5 * 5, defense, defense + 2, suffix}) {
			const size_t width = p == defense ? 2 : 5;
			auto extra = good;
			extra.insert(p, good.substr(p, width));
			CHECK(!decode(extra));
			auto missing = good;
			missing.erase(p, width);
			CHECK(!decode(missing));
		}
		auto badFlag = good;
		badFlag[defense + 1] = 2;
		CHECK(!decode(badFlag));
		auto invalidValue = good;
		const auto minimum = std::numeric_limits<int32_t>::min();
		std::memcpy(invalidValue.data() + suffix + 1, &minimum, sizeof(minimum));
		CHECK(!decode(invalidValue));
		CHECK(!decode(good + "x"));
		auto bad = good;
		bad.back() = 0;
		PropStream in;
		in.init(bad.data(), bad.size());
		auto c = Condition::createCondition(in);
		CHECK(c && c->setParam(CONDITION_PARAM_STAT_MAGICPOINTS, 19));
		const auto before = in.size();
		CHECK(!c->unserialize(in) && before == in.size());
		CHECK(c->getParam(CONDITION_PARAM_STAT_MAGICPOINTS) == 19);
	}
}

TEST_CASE(condition_list_is_atomic_and_requires_exact_boundaries)
{
	std::forward_list<Condition_ptr> staged;
	const auto good = fixture(false);
	const auto legacy = fixture(true);
	ConditionGeneric other(CONDITIONID_COMBAT, CONDITION_INFIGHT, 1234);
	const auto generic = encode(other);
	CHECK(Condition::readPersistentList(legacy + generic + good, staged));
	CHECK(std::distance(staged.begin(), staged.end()) == 3);
	const auto head = staged.front();
	CHECK(head->getParam(CONDITION_PARAM_STAT_MAGICPOINTS) == 5);
	CHECK((*std::next(staged.begin()))->getType() == CONDITION_INFIGHT);
	for (const auto& bad : {good + legacy.substr(0, legacy.size() - 1), good + "x", good + generic.substr(0, 3),
	                        generic.substr(0, generic.size() - 1) + good, good + char(CONDITIONATTR_END),
	                        good + generic.substr(0, generic.size() - 1)}) {
		CHECK(!Condition::readPersistentList(bad, staged));
		CHECK(staged.front() == head && std::distance(staged.begin(), staged.end()) == 3);
	}
	CHECK(Condition::readPersistentList({}, staged) && staged.empty());
}


TEST_CASE(light_condition_round_trip_with_existing_saved_format)
{
	constexpr int32_t remainingLight = 368000;
	auto original = Condition::createCondition(CONDITIONID_COMBAT, CONDITION_LIGHT, remainingLight);
	CHECK(original);
	CHECK(original->setParam(CONDITION_PARAM_LIGHT_LEVEL, 6));
	CHECK(original->setParam(CONDITION_PARAM_LIGHT_COLOR, 215));
	const auto written = encode(*original);
	// Existing persistent writer uses 32-bit light fields; keep that format.
	const auto restored = decode(written);
	CHECK(restored && restored->getType() == CONDITION_LIGHT);
	CHECK(restored->getTicks() == remainingLight);
	CHECK(restored->getParam(CONDITION_PARAM_LIGHT_LEVEL) == 6);
	CHECK(restored->getParam(CONDITION_PARAM_LIGHT_COLOR) == 215);
	CHECK(encode(*restored) == written);
	ConditionGeneric other(CONDITIONID_COMBAT, CONDITION_DRUNK, 1234);
	const auto adjacent = encode(other);
	std::forward_list<Condition_ptr> staged;
	CHECK(Condition::readPersistentList(written + adjacent, staged));
	CHECK(std::distance(staged.begin(), staged.end()) == 2);
}

TEST_CASE(empty_light_condition_is_ignored)
{
	auto empty = Condition::createCondition(CONDITIONID_COMBAT, CONDITION_LIGHT, 1000);
	CHECK(empty);
	Player player(nullptr);
	CHECK(!empty->startCondition(&player));
}

TFS_TEST_MAIN()
