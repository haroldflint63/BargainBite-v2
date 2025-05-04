package com.bargainbits.repository;

import org.springframework.data.jpa.repository.JpaRepository;

import com.bargainbits.model.PriceSubmission;

public interface PriceSubmissionRepository extends JpaRepository<PriceSubmission, Integer> {
}
// This interface extends JpaRepository, which provides CRUD operations for the PriceSubmission entity.
// The primary key for the PriceSubmission entity is of type Integer, which is the ID of the price submission.