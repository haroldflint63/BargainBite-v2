package com.bargainbits.service;

import java.util.List;
import java.util.Optional;

import org.springframework.stereotype.Service;

import com.bargainbits.model.PriceSubmission;
import com.bargainbits.repository.PriceSubmissionRepository;


@Service
public class PriceSubmissionService {

    private final PriceSubmissionRepository priceSubmissionRepository;

    public PriceSubmissionService(PriceSubmissionRepository priceSubmissionRepository) {
        this.priceSubmissionRepository = priceSubmissionRepository;
    }

    // Gets all price submissions
    public List<PriceSubmission> getAllSubmissions() {
        return priceSubmissionRepository.findAll();
    }

    // Gets it by ID
    public Optional<PriceSubmission> getSubmissionById(Integer id) {
        return priceSubmissionRepository.findById(id);
    }

    // Update or create a new submission
    public PriceSubmission saveSubmission(PriceSubmission submission) {
        return priceSubmissionRepository.save(submission);
    }

    // Delete by ID
    public void deleteSubmission(Integer id) {
        priceSubmissionRepository.deleteById(id);
    }

    // find by food name
    public List<PriceSubmission> getSubmissionsByFoodName(String name) {
        return priceSubmissionRepository.findByFoodName(name);
    }
}